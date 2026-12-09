import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/mushaf_packs.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/pack_downloader.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';

import '../../helpers/fake_pack_downloader.dart';
import '../../helpers/svg_page_fixtures.dart';

const _text = PackNotificationText(
  runningTitle: 'Downloading',
  runningBody: '{progress}',
  completeTitle: 'Done',
  completeBody: 'Offline now',
  errorTitle: 'Failed',
  errorBody: 'Open settings',
);

void main() {
  late Directory root;
  late FakePackDownloader downloader;
  late ProviderContainer container;
  late FakePageServer server;

  setUp(() {
    server = FakePageServer();
    MushafPack.settleDelay = const Duration(milliseconds: 10);
    root = Directory.systemTemp.createTempSync('mushaf_pack');
    downloader = FakePackDownloader();
    container = ProviderContainer(
      overrides: [
        packDownloaderProvider.overrideWithValue(downloader),
        svgPageStoreProvider.overrideWith(
          (ref, edition) => SvgPageStore(
            root: () async => root,
            manifest: () async => fixtureManifest(),
            fetch: (_) async => throw StateError('no network in this test'),
            fetchRange: server.fetchRange,
          ),
        ),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    root.deleteSync(recursive: true);
  });

  /// Puts an archive where the system downloader writes it.
  File arrived(String extension, {List<int>? bytes}) =>
      File('${root.path}/mushaf/svg/hafs-kfqc/pack/hafs-kfqc-$extension.zip')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes ?? fixtureArchive(extension));

  const svgPath = 'svg/hafs-kfqc/pack/hafs-kfqc-svg.zip';
  final group = MushafPack.groupOf(MushafEditions.hafs);

  /// The parts the download asked for.
  List<PackFile> parts() => downloader.enqueued[group]!;

  /// Puts [part] where the system downloader writes it.
  void arrivedPart(PackFile part) {
    final range = part.range!;
    File('${root.path}/mushaf/${part.path}')
      ..createSync(recursive: true)
      ..writeAsBytesSync(
        server.archives[part.url.pathSegments.last]!.sublist(
          range.start,
          range.end + 1,
        ),
      );
  }

  Future<PackProgress> progress() =>
      container.read(mushafPackProvider(MushafEditions.hafs).future);

  /// Waits until the pack has taken in what happened: nothing left to
  /// unpack, and its state no longer unpacking. Unpacking takes longer on a
  /// busy machine, so this waits for it rather than a fixed time.
  Future<void> settled([ProviderContainer? on]) async {
    final target = on ?? container;
    final pack = Directory('${root.path}/mushaf/svg/hafs-kfqc/pack');
    // Long enough for a finished file to be noticed (settleDelay).
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (var waited = 0; waited < 200; waited++) {
      final state = target.read(mushafPackProvider(MushafEditions.hafs)).value;
      final waiting = pack.existsSync() && pack.listSync().isNotEmpty;
      if (state != null && !state.installing && !waiting) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  test('starts empty: no page on the device, nothing running', () async {
    final state = await progress();
    expect((state.done, state.total), (0, 6));
    expect(state.active, isFalse);
    expect(state.partial, isFalse);
  });

  test(
    'start downloads the archives in parts, as one notified group',
    () async {
      await progress();
      await container
          .read(mushafPackProvider(MushafEditions.hafs).notifier)
          .start(_text);
      expect(downloader.notificationRequests, 1);
      expect(parts(), hasLength(2));
      expect(parts().first.path, startsWith('$svgPath@'));
      expect(
        parts().last.path,
        startsWith('svg/hafs-kfqc/pack/hafs-kfqc-json.zip@'),
      );
      expect(downloader.texts[MushafPack.groupOf(MushafEditions.hafs)], _text);
      final state = await progress();
      expect((state.active, state.transfer), (true, 0.0));
    },
  );

  test(
    'the progress is the share of all the parts\' bytes that arrived',
    () async {
      await progress();
      await container
          .read(mushafPackProvider(MushafEditions.hafs).notifier)
          .start(_text);
      final [svg, json] = parts();
      downloader
        ..move(group, json.path, 1)
        ..move(group, svg.path, 0.5);
      await Future<void>.delayed(Duration.zero);
      final expected =
          (svg.bytes * 0.5 + json.bytes) / (svg.bytes + json.bytes);
      expect((await progress()).transfer, closeTo(expected, 1e-9));
      // Another group's download does not move it.
      downloader.move('something-else', svg.path, 0.9);
      await Future<void>.delayed(Duration.zero);
      expect((await progress()).transfer, closeTo(expected, 1e-9));
    },
  );

  test('a part that arrives is kept at once, while the other still comes '
      'down', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    final [svg, _] = parts();
    arrivedPart(svg);
    downloader.finish(group, svg.path);
    await settled();
    final state = await progress();
    expect(state.done, 3);
    expect(state.active, isTrue);
    expect(state.complete, isFalse);
  });

  test('arrived archives are installed, and the download ends', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    for (final part in parts()) {
      arrivedPart(part);
      downloader.finish(group, part.path);
    }
    final ready = Completer<PackProgress>();
    final subscription = container.listen(
      mushafPackProvider(MushafEditions.hafs),
      (_, next) {
        final value = next.value;
        if (value != null &&
            value.complete &&
            !value.active &&
            !value.installing &&
            !ready.isCompleted) {
          ready.complete(value);
        }
      },
      fireImmediately: true,
    );
    addTearDown(subscription.close);
    final state = await ready.future.timeout(const Duration(seconds: 10));
    expect((state.done, state.total), (6, 6));
    expect(state.complete, isTrue);
    expect(state.active, isFalse);
    expect(state.installing, isFalse);
    expect(state.bytes, greaterThan(0));
  });

  test('an archive that came back broken installs nothing', () async {
    await progress();
    arrived('svg', bytes: '<html>503</html>'.codeUnits);
    downloader.finish(
      MushafPack.groupOf(MushafEditions.hafs),
      svgPath,
      ok: false,
    );
    await settled();
    final state = await progress();
    expect(state.done, 0);
    expect(state.installing, isFalse);
  });

  test(
    'while archives are unpacked, the pages ready so far are counted',
    () async {
      MushafPack.installPoll = const Duration(milliseconds: 5);
      addTearDown(() => MushafPack.installPoll = const Duration(seconds: 1));
      arrived('svg');
      arrived('json');
      final seen = <PackProgress>[];
      container.listen(mushafPackProvider(MushafEditions.hafs), (_, next) {
        if (next.value case final value?) seen.add(value);
      }, fireImmediately: true);
      await progress();
      await settled();
      // It said it was unpacking, and ended with every page and no spinner.
      expect(seen.any((state) => state.installing), isTrue);
      expect(seen.last.installing, isFalse);
      expect(seen.last.complete, isTrue);
      // The count never went backwards while unpacking.
      final counts = [for (final state in seen) state.done];
      expect(counts, [...counts]..sort());
    },
  );

  test('archives that arrived while the app was closed are installed when '
      'it opens', () async {
    arrived('svg');
    arrived('json');
    await progress();
    await settled();
    expect((await progress()).complete, isTrue);
  });

  test('archives waiting to be unpacked show as being made ready from the '
      'first state, never as missing', () async {
    arrived('svg');
    arrived('json');
    final first = await progress();
    expect(first.installing, isTrue);
    expect(first.partial, isFalse);
    await settled();
    final last = await progress();
    expect(last.installing, isFalse);
    expect(last.complete, isTrue);
  });

  test('the reader\'s start-up check unpacks a Mushaf that waits, and '
      'leaves the downloader alone when none does', () async {
    expect(
      await container.read(waitingPackProvider(MushafEditions.hafs).future),
      isFalse,
    );
    // Nothing waits: the pack's state, which asks the downloader, is not made.
    expect(container.exists(mushafPackProvider(MushafEditions.hafs)), isFalse);

    final again = ProviderContainer(
      overrides: [
        packDownloaderProvider.overrideWithValue(downloader),
        svgPageStoreProvider.overrideWith(
          (ref, edition) => SvgPageStore(
            root: () async => root,
            manifest: () async => fixtureManifest(),
            fetch: (_) async => throw StateError('no network in this test'),
            fetchRange: server.fetchRange,
          ),
        ),
      ],
    );
    addTearDown(again.dispose);
    arrived('svg');
    arrived('json');
    expect(
      await again.read(waitingPackProvider(MushafEditions.hafs).future),
      isTrue,
    );
    await settled(again);
    final state = await again.read(
      mushafPackProvider(MushafEditions.hafs).future,
    );
    expect(state.complete, isTrue);
  });

  test('files of another download group are ignored', () async {
    final before = await progress();
    downloader.finish('something-else', 'x');
    await settled();
    expect(await progress(), before);
  });

  test('a download cannot be started twice', () async {
    await progress();
    final notifier = container.read(
      mushafPackProvider(MushafEditions.hafs).notifier,
    );
    await notifier.start(_text);
    await notifier.start(_text);
    expect(downloader.notificationRequests, 1);
  });

  test('cancel keeps the pages; delete removes them', () async {
    arrived('svg');
    arrived('json');
    await progress();
    await settled();
    final notifier = container.read(
      mushafPackProvider(MushafEditions.hafs).notifier,
    );
    await notifier.cancel();
    expect(downloader.cancelled, [MushafPack.groupOf(MushafEditions.hafs)]);
    expect((await progress()).done, 6);
    await notifier.delete();
    expect((await progress()).done, 0);
    expect(
      Directory('${root.path}/mushaf/svg/hafs-kfqc').existsSync(),
      isFalse,
    );
  });

  test('coming back to the app collects what finished meanwhile', () async {
    await progress();
    arrived('svg');
    arrived('json');
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .refresh();
    expect(downloader.resumes, 1);
    expect((await progress()).complete, isTrue);
  });

  void controls() {
    Future<MushafPack> started() async {
      await progress();
      final notifier = container.read(
        mushafPackProvider(MushafEditions.hafs).notifier,
      );
      await notifier.start(_text);
      return notifier;
    }

    test(
      'pause stops the system tasks, keeps arrived parts, and says so',
      () async {
        final notifier = await started();
        final [svg, _] = parts();
        arrivedPart(svg);
        downloader.finish(group, svg.path);
        await settled();
        await notifier.pause();
        expect(downloader.cancelled, [group]);
        final state = await progress();
        expect(
          (state.active, state.paused, state.failed),
          (false, true, false),
        );
        expect(state.partial, isFalse);
        expect(state.done, 3);
      },
    );

    test('resume asks only for the parts still missing', () async {
      final notifier = await started();
      final [svg, json] = parts();
      arrivedPart(svg);
      downloader.finish(group, svg.path);
      await settled();
      await notifier.pause();
      await notifier.start(_text);
      expect(downloader.notificationRequests, 2);
      expect(parts().map((part) => part.path), isNot(contains(svg.path)));
      expect(parts(), isNotEmpty);
      expect(json.path, startsWith('svg/hafs-kfqc/pack/hafs-kfqc-json.zip@'));
      final state = await progress();
      expect((state.active, state.paused), (true, false));
    });

    test('pause does nothing when no download runs', () async {
      await progress();
      await container
          .read(mushafPackProvider(MushafEditions.hafs).notifier)
          .pause();
      expect(downloader.cancelled, isEmpty);
      expect((await progress()).paused, isFalse);
    });

    test('cancel leaves no paused, failed or active state behind', () async {
      final notifier = await started();
      await notifier.pause();
      await notifier.cancel();
      var state = await progress();
      expect((state.active, state.paused, state.failed), (false, false, false));
      // Cancel while running, then start again: not stuck.
      await notifier.start(_text);
      await notifier.cancel();
      state = await progress();
      expect(state.active, isFalse);
      await notifier.start(_text);
      expect((await progress()).active, isTrue);
    });

    test(
      'a part that could not be fetched ends as failed, and retry works',
      () async {
        final notifier = await started();
        for (final part in parts()) {
          downloader.finish(group, part.path, ok: false);
        }
        await settled();
        final state = await progress();
        expect(
          (state.active, state.failed, state.partial),
          (false, true, false),
        );
        await notifier.start(_text);
        final again = await progress();
        expect((again.active, again.failed), (true, false));
      },
    );

    test(
      'a restart reads a paused download as a partly downloaded one',
      () async {
        final notifier = await started();
        final [svg, _] = parts();
        arrivedPart(svg);
        downloader.finish(group, svg.path);
        await settled();
        await notifier.pause();
        container.invalidate(mushafPackProvider(MushafEditions.hafs));
        final state = await progress();
        expect((state.paused, state.partial, state.done), (false, true, 3));
      },
    );
  }

  controls();
}

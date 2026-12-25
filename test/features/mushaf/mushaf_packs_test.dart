import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/feature_store.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/features/mushaf/application/mushaf_packs.dart';
import 'package:mre_quran/core/downloads/download_job.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/pack_downloader.dart';
import 'package:mre_quran/features/mushaf/data/pack_unpacker.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/data/watched_page_store.dart';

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

/// The switches kept on the phone, as the background job reads them.
class _Switches extends FeatureStore {
  const _Switches(this.features);

  final Features features;

  @override
  Future<Features> load() async => features;
}

void main() {
  // The pack listens for the app coming back to the front.
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakePackDownloader downloader;
  late ProviderContainer container;
  late FakePageServer server;

  /// The phone is on Wi-Fi with no internet behind it.
  late bool deadEnd;
  late _CountingJob job;

  /// A container over the same device and system downloader, as the app has
  /// when it opens again.
  ProviderContainer open({Features features = Features.all}) =>
      ProviderContainer(
        overrides: [
          initialFeaturesProvider.overrideWithValue(features),
          featureStoreProvider.overrideWithValue(_Switches(features)),
          packDownloaderProvider.overrideWithValue(downloader),
          downloadJobProvider.overrideWithValue(job),
          networkKindProvider.overrideWithValue(
            () async => server.offline ? NetworkKind.offline : NetworkKind.wifi,
          ),
          serverAnswersProvider.overrideWithValue(
            (_) async => !deadEnd && !server.offline,
          ),
          svgPageStoreProvider.overrideWith(
            (ref, edition) => SvgPageStore(
              // Each reading in a folder of its own, as on a phone.
              root: () async => edition == MushafEditions.hafs
                  ? root
                  : Directory('${root.path}/${edition.id}'),
              manifest: () async => fixtureManifest(),
              fetch: (_) async => throw StateError('no network in this test'),
              fetchRange: server.fetchRange,
              index: fixtureIndex,
            ),
          ),
        ],
      );

  setUp(() {
    server = FakePageServer();
    deadEnd = false;
    job = _CountingJob();
    MushafPack.settleDelay = const Duration(milliseconds: 10);
    MushafPack.dismissDelay = const Duration(milliseconds: 50);
    root = Directory.systemTemp.createTempSync('mushaf_pack');
    downloader = FakePackDownloader();
    container = open();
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

  test('a new run gives the download its notification words again', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    downloader.texts.clear();
    container.dispose();
    container = open();
    await progress();
    expect(downloader.texts[group], isNotNull);
    expect(downloader.texts[group]!.runningTitle, _text.runningTitle);
  });

  test('a part the connection failed is told as that, once', () async {
    await progress();
    final told = <PackFailure>[];
    container.listen(packFailureProvider, (_, next) {
      if (next != null) told.add(next);
    });
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    for (final part in parts()) {
      downloader.finish(group, part.path, ok: false, noInternet: true);
    }
    await settled();
    final state = await progress();
    expect((state.failed, state.noInternet, state.active), (true, true, false));
    expect(told.map((each) => (each.edition, each.noInternet)), [
      (MushafEditions.hafs, true),
    ]);
    // Tried again, the failure is forgotten.
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    final again = await progress();
    expect((again.failed, again.noInternet), (false, false));
  });

  test('a part held for want of a connection shows as waiting', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    downloader.move(group, parts().first.path, 0.5);
    await Future<void>.delayed(Duration.zero);
    server.offline = true;
    downloader.hold(group, parts().first.path);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((await progress()).waiting, isTrue);
    // It moves again: no longer waiting.
    server.offline = false;
    downloader.move(group, parts().first.path, 0.7);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((await progress()).waiting, isFalse);
  });

  test('offline, the request is kept and said while the parts are still being '
      'handed over', () async {
    await progress();
    server.offline = true;
    final handOver = downloader.handOver = Completer<void>();
    var told = 0;
    final started = container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text, onWaiting: () => told++);
    for (var i = 0; i < 500 && told == 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(told, 1);
    expect(downloader.enqueued, isEmpty);
    final store = container.read(svgPageStoreProvider(MushafEditions.hafs));
    expect(await store.wanted(), isNotNull);
    expect((await progress()).waiting, isTrue);
    handOver.complete();
    await started;
    expect(parts(), isNotEmpty);
    expect((await progress()).waiting, isTrue);
  });

  test('on a Wi-Fi that leads nowhere the download is kept and said to wait, '
      'with no wait for the server', () async {
    await progress();
    deadEnd = true;
    var told = 0;
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text, onWaiting: () => told++);
    expect(told, 1);
    expect((await progress()).waiting, isTrue);
    // The app's own file list served: the server was not asked for one.
    expect(server.ranges, isEmpty);
    // Opened again while the system still holds it, it says the same.
    container.dispose();
    container = open();
    await progress();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((await progress()).waiting, isTrue);
    // A part moves: the internet is there.
    downloader.move(group, parts().first.path, 0.5);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((await progress()).waiting, isFalse);
  });

  for (final pausing in [true, false]) {
    test('${pausing ? 'paused' : 'stopped'} while the parts are being handed '
        'over, none of them is downloaded', () async {
      await progress();
      final handOver = downloader.handOver = Completer<void>();
      final pack = container.read(
        mushafPackProvider(MushafEditions.hafs).notifier,
      );
      final started = pack.start(_text);
      final store = container.read(svgPageStoreProvider(MushafEditions.hafs));
      for (var i = 0; i < 500 && await store.wanted() == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final ended = pausing ? pack.pause() : pack.cancel();
      // The system has nothing to drop yet: the parts are still on their way.
      for (var i = 0; i < 500 && downloader.cancelled.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      handOver.complete();
      await ended;
      await started;
      expect(downloader.running[group], isNull);
      expect(await store.wanted(), isNull);
      expect((await progress()).active, isFalse);
      expect((await progress()).paused, pausing);
    });
  }

  test('a download handed over is kept for the background', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    expect(job.kept, 1);
  });

  test('a download that stopped is taken up on coming back', () async {
    await progress();
    final pack = container.read(
      mushafPackProvider(MushafEditions.hafs).notifier,
    );
    await pack.start(_text);
    for (final part in parts()) {
      downloader.finish(group, part.path, ok: false, noInternet: true);
    }
    await settled();
    expect((await progress()).failed, isTrue);
    downloader.enqueued.clear();
    await pack.refresh();
    expect(parts(), isNotEmpty);
    final again = await progress();
    expect((again.active, again.failed), (true, false));
  });

  SvgPageStore wantedStore() =>
      container.read(svgPageStoreProvider(MushafEditions.hafs));

  test('in the background, what the system no longer holds is asked for '
      'again', () async {
    await wantedStore().setWanted(_text);
    expect(await carryOnDownloads(container), isTrue);
    expect(parts(), isNotEmpty);
    expect(downloader.texts[group]?.runningTitle, _text.runningTitle);
  });

  test(
    'in the background, what the system still holds is left to it',
    () async {
      await wantedStore().setWanted(_text);
      downloader.running[group] = [svgPath];
      expect(await carryOnDownloads(container), isTrue);
      expect(downloader.enqueued, isEmpty);
    },
  );

  test('in the background, a reading that is all here is forgotten', () async {
    await wantedStore().setWanted(_text);
    arrived('svg');
    arrived('json');
    expect(await carryOnDownloads(container), isFalse);
    expect(downloader.enqueued, isEmpty);
    expect(await wantedStore().wanted(), isNull);
  });

  test('switched off, a download asked for is kept and not asked for again, '
      'by the app or in the background', () async {
    container.dispose();
    container = open(features: Features.of(const ['adhkar']));
    await wantedStore().setWanted(_text);
    expect(await carryOnDownloads(container), isFalse);
    await progress();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(downloader.enqueued, isEmpty);
    expect(await wantedStore().wanted(), isNotNull);
  });

  test('in the background, with nothing asked for, nothing is done', () async {
    expect(await carryOnDownloads(container), isFalse);
    expect(downloader.enqueued, isEmpty);
  });

  test('the request is forgotten once every page is here', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    final store = container.read(svgPageStoreProvider(MushafEditions.hafs));
    expect(await store.wanted(), isNotNull);
    for (final part in parts()) {
      arrivedPart(part);
      downloader.finish(group, part.path);
    }
    await settled();
    // Forgotten a moment after the pages are counted.
    for (var i = 0; i < 200 && await store.wanted() != null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect((await progress()).complete, isTrue);
    expect(await store.wanted(), isNull);
  });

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

    final again = open();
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

  // One figure for the ring, the bar and the percent.
  test('at rest the figure is the share of the pages on the device', () {
    const state = PackProgress(done: 3, total: 6, active: false);
    expect(state.overall, 0.5);
  });

  test('a page file counts half once it has arrived and whole once it is '
      'kept', () {
    const downloading = PackProgress(
      done: 0,
      total: 4,
      active: true,
      transfer: 0.5,
    );
    expect(downloading.overall, 0.25);
    const unpacking = PackProgress(
      done: 2,
      total: 4,
      active: false,
      installing: true,
      transfer: 1,
    );
    expect(unpacking.overall, 0.75);
  });

  test('a download carried on starts from the pages kept', () {
    const state = PackProgress(done: 3, total: 6, active: true, start: 0.5);
    expect(state.overall, 0.5);
  });

  test('it only rises through the download and the unpacking, and the '
      'download ends with its last part', () async {
    MushafPack.installPoll = const Duration(milliseconds: 5);
    addTearDown(() => MushafPack.installPoll = const Duration(seconds: 1));
    await progress();
    final seen = <PackProgress>[];
    container.listen(mushafPackProvider(MushafEditions.hafs), (_, next) {
      if (next.value case final value?) seen.add(value);
    }, fireImmediately: true);
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    final [svg, json] = parts();
    downloader
      ..move(group, svg.path, 0.5)
      ..move(group, json.path, 0.5);
    await Future<void>.delayed(Duration.zero);
    for (final part in [svg, json]) {
      arrivedPart(part);
      downloader.finish(group, part.path);
    }
    await Future<void>.delayed(Duration.zero);
    // Nothing is left to download or pause; the unpacking goes on.
    final ended = container
        .read(mushafPackProvider(MushafEditions.hafs))
        .value!;
    expect((ended.active, ended.installing), (false, true));
    expect(ended.overall, greaterThanOrEqualTo(0.5));
    await settled();
    final figures = [for (final state in seen) state.overall];
    expect(figures, [...figures]..sort());
    expect(seen.last.complete, isTrue);
    expect(figures.last, 1);
  });

  test('a pack opened again while the system still downloads follows the '
      'download on', () async {
    await progress();
    await container
        .read(mushafPackProvider(MushafEditions.hafs).notifier)
        .start(_text);
    final [svg, json] = parts();
    // The app is closed and opened again; the system went on.
    final again = open();
    addTearDown(again.dispose);
    final first = await again.read(
      mushafPackProvider(MushafEditions.hafs).future,
    );
    expect(first.active, isTrue);
    downloader.move(group, json.path, 1);
    await Future<void>.delayed(Duration.zero);
    final moved = again.read(mushafPackProvider(MushafEditions.hafs)).value!;
    expect(
      moved.transfer,
      closeTo(json.bytes / (svg.bytes + json.bytes), 1e-9),
    );
    expect(moved.overall, greaterThan(0));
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

  for (final pausing in [true, false]) {
    test('parts the system kept after ${pausing ? 'a pause' : 'a cancel'} are '
        'taken back again, not shown as downloading', () async {
      await progress();
      final notifier = container.read(
        mushafPackProvider(MushafEditions.hafs).notifier,
      );
      await notifier.start(_text);
      downloader.stubborn = 1;
      await (pausing ? notifier.pause() : notifier.cancel());
      await settled();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final state = await progress();
      expect((state.active, state.paused), (false, pausing));
      expect(downloader.cancelled, [group, group]);
      expect(await downloader.pending(group), isEmpty);
    });

    test('${pausing ? 'pausing' : 'cancelling'} while parts are unpacked '
        'shows it stopped at once, not still being made ready', () async {
      await progress();
      final notifier = container.read(
        mushafPackProvider(MushafEditions.hafs).notifier,
      );
      await notifier.start(_text);
      Future<void>? stopping;
      final seen = <PackProgress>[];
      container.listen(mushafPackProvider(MushafEditions.hafs), (_, next) {
        final value = next.value;
        if (value == null) return;
        if (stopping != null) seen.add(value);
        if (value.active && value.installing) {
          stopping ??= Future(pausing ? notifier.pause : notifier.cancel);
        }
      });
      final [svg, _] = parts();
      arrivedPart(svg);
      downloader.finish(group, svg.path);
      for (var i = 0; i < 100 && stopping == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await stopping;
      await settled();
      final state = await progress();
      expect(
        (state.active, state.installing, state.paused),
        (false, false, pausing),
      );
      final stopped = seen.indexWhere((value) => !value.active);
      expect(
        seen.skip(stopped).where((value) => value.installing || value.active),
        isEmpty,
      );
      // What had arrived is kept.
      expect(state.done, 3);
    });
  }

  test('parts left by a download nobody asks for are not taken up by a new '
      'run', () async {
    downloader.running[group] = ['$svgPath@0-9'];
    final state = await progress();
    expect(state.active, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(downloader.cancelled, [group]);
  });

  test(
    'pages that come onto the device outside a download are counted',
    () async {
      final store = WatchedPageStore(
        root: () async => root,
        manifest: () async => fixtureManifest(),
        fetchRange: server.fetchRange,
        index: fixtureIndex,
      );
      addTearDown(store.close);
      final watched = ProviderContainer(
        overrides: [
          initialFeaturesProvider.overrideWithValue(Features.all),
          packDownloaderProvider.overrideWithValue(downloader),
          downloadJobProvider.overrideWithValue(job),
          networkKindProvider.overrideWithValue(() async => NetworkKind.wifi),
          serverAnswersProvider.overrideWithValue((_) async => true),
          svgPageStoreProvider.overrideWith((ref, edition) => store),
        ],
      );
      addTearDown(watched.dispose);
      final pack = mushafPackProvider(MushafEditions.hafs);
      watched.listen(pack, (_, _) {});
      expect((await watched.read(pack.future)).done, 0);
      arrived('svg');
      arrived('json');
      await store.install();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(watched.read(pack).value!.done, 6);
    },
  );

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

    test('carrying on at once after a pause is not undone by the pause\'s '
        'late reading of the disk', () async {
      final notifier = await started();
      // Not waited for: its reading of the disk ends after the carry-on.
      final pausing = notifier.pause();
      while (!(container
          .read(mushafPackProvider(MushafEditions.hafs))
          .value!
          .paused)) {
        await Future<void>.delayed(Duration.zero);
      }
      await notifier.start(_text);
      await pausing;
      await settled();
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

  MushafPack pack([ProviderContainer? on]) =>
      (on ?? container).read(mushafPackProvider(MushafEditions.hafs).notifier);

  /// Waits for [done], which takes real file work.
  Future<void> until(bool Function() done) async {
    for (var waited = 0; waited < 200 && !done(); waited++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test(
    'asked for without the internet, it goes to the system to wait',
    () async {
      server.offline = true;
      await progress();
      await pack().start(_text);
      expect(parts(), hasLength(2));
      var state = await progress();
      expect((state.active, state.waiting), (true, true));
      // The internet is back: the system starts it.
      server.offline = false;
      downloader.move(group, parts().first.path, 0.5);
      await Future<void>.delayed(Duration.zero);
      state = await progress();
      expect((state.active, state.waiting), (true, false));
    },
  );

  test('a download the system dropped is asked for again, without asking '
      'the person', () async {
    await progress();
    await pack().start(_text);
    // As iOS does when the app is swiped away.
    downloader.running.clear();
    downloader.enqueued.clear();
    container.dispose();
    container = open();
    await progress();
    await until(() => downloader.enqueued.isNotEmpty);
    expect(parts(), hasLength(2));
    expect(downloader.notificationRequests, 1);
  });

  for (final stop in ['pause', 'cancel']) {
    test('$stop is seen at once, while the system still takes the parts '
        'back', () async {
      await progress();
      await pack().start(_text);
      final takingBack = downloader.takingBack = Completer<void>();
      final stopping = stop == 'pause' ? pack().pause() : pack().cancel();
      await until(() => downloader.cancelled.isNotEmpty);
      expect((await progress()).active, isFalse);
      // A look at the disk meanwhile does not bring the download back.
      final looked = pack().refresh();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect((await progress()).active, isFalse);
      takingBack.complete();
      await stopping;
      await looked;
      expect((await progress()).active, isFalse);
      expect(downloader.running[group], isNull);
    });
  }

  test('carried on while a stop is still taking the parts back, the new '
      'parts are kept', () async {
    await progress();
    await pack().start(_text);
    final takingBack = downloader.takingBack = Completer<void>();
    final stopping = pack().cancel();
    await until(() => downloader.cancelled.isNotEmpty);
    downloader.enqueued.clear();
    final started = pack().start(_text);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(downloader.enqueued, isEmpty);
    takingBack.complete();
    await stopping;
    await started;
    expect(downloader.running[group], isNotEmpty);
    expect((await progress()).active, isTrue);
  });

  test("stopped from the notification, the download stays stopped", () async {
    await progress();
    await pack().start(_text);
    // One part the system did not know the notification by.
    downloader.stopFromNotification(group, left: [parts().last.path]);
    await until(() => downloader.cancelled.isNotEmpty);
    await until(() => downloader.running[group] == null);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect((await progress()).active, isFalse);
    expect(await wantedStore().wanted(), isNull);
    downloader.enqueued.clear();
    expect(await carryOnDownloads(container), isFalse);
    container.dispose();
    container = open();
    await progress();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(downloader.enqueued, isEmpty);
  });

  test('a late cancel of an earlier request, or one for want of a '
      'connection, stops nothing', () async {
    await progress();
    await pack().start(_text);
    final running = [...downloader.running[group]!];
    downloader.stopFromNotification(group, request: 'earlier', left: running);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    server.offline = true;
    downloader.stopFromNotification(group, left: running);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(downloader.cancelled, isEmpty);
    expect((await progress()).active, isTrue);
    expect(await wantedStore().wanted(), isNotNull);
  });

  test('with the app closed, a part cancelled by the notification forgets the '
      'request', () async {
    await progress();
    await pack().start(_text);
    TaskStatusUpdate cancelled(String request) => TaskStatusUpdate(
      DownloadTask(
        url: 'https://example.com/part',
        directory: 'mushaf/svg/hafs-kfqc/pack',
        displayName: request,
      ),
      TaskStatus.canceled,
    );
    Future<void> heard(String request, {bool reachable = true}) =>
        forgetStoppedPart(
          cancelled(request),
          root,
          reachable: (_) async => reachable,
        );
    await heard('earlier');
    await heard(downloader.requests[group]!, reachable: false);
    expect(await wantedStore().wanted(), isNotNull);
    // Carried on while the server is looked up: the new request stays.
    await forgetStoppedPart(
      cancelled(downloader.requests[group]!),
      root,
      reachable: (_) async {
        await wantedStore().setWanted(_text);
        return true;
      },
    );
    expect(await wantedStore().wanted(), isNotNull);
    await heard((await wantedStore().wantedRequest())!);
    expect(await wantedStore().wanted(), isNull);
  });

  test('a part of a download no longer asked for is not started', () async {
    await progress();
    await pack().start(_text);
    Task part(String request) => DownloadTask(
      url: 'https://example.com/part',
      directory: 'mushaf/svg/hafs-kfqc/pack',
      displayName: request,
    );
    final request = downloader.requests[group]!;
    expect(await isStoppedPart(part(request), root), isFalse);
    // Asked for anew since: the older parts are not the ones wanted.
    expect(await isStoppedPart(part('earlier'), root), isTrue);
    await pack().pause();
    expect(await isStoppedPart(part(request), root), isTrue);
    // Nothing that cannot be told stops a part.
    expect(await isStoppedPart(part(''), root), isFalse);
    expect(
      await isStoppedPart(part(request), Directory('${root.path}/nowhere')),
      isFalse,
    );
    await wantedStore().setWanted(_text);
    final file = root
        .listSync(recursive: true)
        .whereType<File>()
        .singleWhere((file) => file.path.endsWith('wanted.json'));
    file.writeAsStringSync('{"requ');
    expect(await isStoppedPart(part(request), root), isFalse);
  });

  test('a failed download is asked for again while the app is open, a few '
      'times, and never once stopped', () async {
    final before = MushafPack.retryDelays;
    addTearDown(() => MushafPack.retryDelays = before);
    MushafPack.retryDelays = const [
      Duration(milliseconds: 30),
      Duration(milliseconds: 60),
    ];
    Future<void> rest() =>
        Future<void>.delayed(const Duration(milliseconds: 400));
    Future<void> failAll() async {
      for (final path in [...downloader.running[group]!]) {
        downloader.finish(group, path, ok: false);
      }
    }

    await progress();
    await pack().start(_text);
    downloader.enqueued.clear();
    for (var tried = 0; tried < 2; tried++) {
      await failAll();
      await until(() => downloader.enqueued.isNotEmpty);
      expect(downloader.enqueued, isNotEmpty, reason: 'try $tried');
      await until(() => downloader.running[group] != null);
      await rest();
      downloader.enqueued.clear();
    }
    // Its limit reached, it rests.
    await failAll();
    await rest();
    expect(downloader.enqueued, isEmpty);
    expect((await progress()).failed, isTrue);

    // Asked for by hand, then stopped as the retry waits.
    await pack().start(_text);
    await failAll();
    await until(() => container.read(packFailureProvider) != null);
    await pack().cancel();
    downloader.enqueued.clear();
    await rest();
    expect(downloader.enqueued, isEmpty);
  });

  test('a part that fails while the download is being stopped is no '
      'failure', () async {
    await progress();
    await pack().start(_text);
    final part = parts().first.path;
    final takingBack = downloader.takingBack = Completer<void>();
    final stopping = pack().cancel();
    await until(() => downloader.cancelled.isNotEmpty);
    downloader.finish(group, part, ok: false);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    takingBack.complete();
    await stopping;
    await settled();
    expect((await progress()).failed, isFalse);
  });

  test('stopped while the background works out what is missing, nothing is '
      'asked for', () async {
    await progress();
    await pack().start(_text);
    downloader.running.clear();
    downloader.enqueued.clear();
    final handOver = downloader.handOver = Completer<void>();
    final carried = carryOnDownloads(container);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await wantedStore().setWanted(null);
    handOver.complete();
    await carried;
    expect(downloader.running[group], isNull);
  });

  test('a stopped download\'s notification is taken down again and again, '
      'until it is asked for once more', () async {
    await progress();
    await pack().start(_text);
    await pack().pause();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    // The system goes on posting it for a while.
    expect(downloader.dismissed.length, greaterThan(2));
    expect(downloader.dismissed.toSet(), {group});
    await pack().start(_text);
    final taken = downloader.dismissed.length;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(downloader.dismissed, hasLength(taken));
  });

  for (final stop in ['pause', 'cancel']) {
    test('after $stop nothing is asked for again', () async {
      await progress();
      await pack().start(_text);
      stop == 'pause' ? await pack().pause() : await pack().cancel();
      downloader.enqueued.clear();
      container.dispose();
      container = open();
      await progress();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(downloader.enqueued, isEmpty);
    });
  }
}

/// Counts how often the background job was asked to keep a download.
class _CountingJob implements DownloadJob {
  int kept = 0;

  @override
  Future<void> keep() async => kept++;
}

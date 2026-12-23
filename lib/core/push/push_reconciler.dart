import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../diagnostics/app_logger.dart';
import 'push_platform.dart';
import 'push_record.dart';

/// The topics a phone belongs to (docs/PUSH.md). A debug build joins only
/// `debug`, so a test never reaches a real person.
Set<String> pushTopics({required String language, required bool debugBuild}) =>
    debugBuild ? const {'debug'} : {'all', 'lang_$language'};

/// Brings what the push service holds in step with what the person allows.
///
/// A phone that never joined, and may not, says nothing to the service.
class PushReconciler {
  /// Creates one.
  PushReconciler({
    required this.platform,
    required this.store,
    required this.debugBuild,
  });

  final PushPlatform platform;
  final PushRecordStore store;
  final bool debugBuild;

  Future<void> _last = Future<void>.value();

  /// Joins and leaves as needed. [wanted] is the person's switch, [allowed]
  /// whether the phone shows the app's notifications. Calls run one after
  /// another, so a quick off and on ends on.
  Future<void> reconcile({
    required bool wanted,
    required bool allowed,
    required String language,
    required String channelName,
  }) => _last = _last.then((_) async {
    try {
      await _apply(wanted, allowed, language, channelName);
    } on Object catch (error) {
      AppLogger.debug('Push not reconciled: ${error.runtimeType}');
    }
  });

  Future<void> _apply(
    bool wanted,
    bool allowed,
    String language,
    String channelName,
  ) async {
    if (!await platform.available()) return;
    await platform.configure(
      language: language,
      channelName: channelName,
      enabled: wanted,
    );
    final record = await store.load();
    final topics = wanted && allowed
        ? pushTopics(language: language, debugBuild: debugBuild)
        : const <String>{};
    // A kept token hash with nothing asked is a token still to be deleted.
    if (topics.isEmpty && record.asked.isEmpty && record.tokenHash == null) {
      return;
    }

    final asked = {...record.asked};
    final joined = {...record.joined};
    var tokenHash = record.tokenHash;
    Future<void> keep() => store.save(
      PushRecord(asked: {...asked}, joined: {...joined}, tokenHash: tokenHash),
    );

    if (topics.isNotEmpty) {
      final now = await _hashOfToken();
      if (now != null && tokenHash != null && now != tokenHash) {
        joined.clear();
        asked.retainAll(topics);
      }
      tokenHash = now ?? tokenHash;
      // The new ones first, so a change of language never leaves a gap.
      for (final topic in topics.difference(joined)) {
        asked.add(topic);
        await keep();
        if (await platform.subscribe(topic)) joined.add(topic);
      }
      // Made by joining, on a first join.
      tokenHash ??= await _hashOfToken();
      await keep();
    }

    for (final topic in asked.difference(topics)) {
      // Forgotten as joined before it is left: a leave the service carries
      // out later must not be taken for a topic still held.
      joined.remove(topic);
      await keep();
      if (await platform.unsubscribe(topic)) asked.remove(topic);
    }
    if (topics.isEmpty) {
      if (await platform.stop()) {
        asked.clear();
        tokenHash = null;
      } else {
        tokenHash ??= '';
      }
    }
    await keep();
  }

  Future<String?> _hashOfToken() async {
    final token = await platform.token();
    return token == null ? null : sha256.convert(utf8.encode(token)).toString();
  }
}

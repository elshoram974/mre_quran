import 'dart:async';

import 'package:mre_quran/core/push/push_platform.dart';
import 'package:mre_quran/core/push/push_record.dart';

/// A push service that notes what it was asked.
class FakePush implements PushPlatform {
  bool present = true;

  /// Whether joining, leaving and stopping are answered with success.
  bool online = true;

  bool stops = true;

  String? currentToken = 'token-1';
  String? held;
  final calls = <String>[];
  final tapped = StreamController<String>.broadcast();

  @override
  Future<bool> available() async => present;

  @override
  Future<void> configure({
    required String language,
    required String channelName,
    required bool enabled,
  }) async {}

  @override
  Future<bool> subscribe(String topic) async {
    calls.add('+$topic');
    return online;
  }

  @override
  Future<bool> unsubscribe(String topic) async {
    calls.add('-$topic');
    return online;
  }

  @override
  Future<String?> token() async {
    calls.add('token');
    return currentToken;
  }

  @override
  Future<bool> stop() async {
    calls.add('stop');
    return online && stops;
  }

  @override
  Stream<String> get taps => tapped.stream;

  @override
  Future<String?> takeTap() async => held;

  /// The calls since the last time, without the token's.
  List<String> take() {
    final taken = [
      for (final call in calls)
        if (call != 'token') call,
    ];
    calls.clear();
    return taken;
  }
}

/// A [PushRecordStore] in memory.
class MemoryPushRecordStore implements PushRecordStore {
  PushRecord record = const PushRecord();

  @override
  Future<PushRecord> load() async => record;

  @override
  Future<void> save(PushRecord value) async => record = value;
}

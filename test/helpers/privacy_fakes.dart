import 'package:mre_quran/features/privacy/data/consent_repository.dart';
import 'package:mre_quran/features/privacy/data/policy_sources.dart';

/// A policy page of [version].
String page(int version) =>
    '<html><head><meta name="policy-version" content="$version"></head><body>'
    '<section lang="ar"><h2>باختصار $version</h2><p>نص طويل للسياسة.</p>'
    '<ul><li>بند <a href="https://example.test">رابط</a></li></ul></section>'
    '<section lang="en"><h2>In short $version</h2><p>The policy text.</p>'
    '</section></body></html>';

class MemoryPolicyCache implements PolicyCache {
  MemoryPolicyCache([this.page]);

  String? page;

  @override
  Future<String?> read() async => page;

  @override
  Future<void> write(String page) async => this.page = page;
}

class FakeFetcher implements PolicyFetcher {
  FakeFetcher(this.page);

  /// What is served; null as when offline.
  String? page;
  int asked = 0;

  @override
  Future<String> fetch(Uri address) async {
    asked++;
    return page ?? (throw Exception('offline'));
  }
}

class MemoryConsentRepository implements ConsentRepository {
  MemoryConsentRepository({this.accepted, this.seen});

  int? accepted;
  int? seen;

  @override
  Future<ConsentRecord> load() async => (accepted: accepted, seen: seen);

  @override
  Future<void> saveAccepted(int version) async => accepted = version;

  @override
  Future<void> saveSeen(int version) async => seen = version;
}

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The copy of the policy page kept on the device.
abstract interface class PolicyCache {
  /// The page kept, or null.
  Future<String?> read();

  /// Keeps [page].
  Future<void> write(String page);
}

/// [PolicyCache] in a file of the app's own storage.
class FilePolicyCache implements PolicyCache {
  /// Creates the cache, in [directory] or the app's support folder.
  const FilePolicyCache({this.directory = getApplicationSupportDirectory});

  /// The folder the file is kept in.
  final Future<Directory> Function() directory;

  Future<File> _file() async =>
      File('${(await directory()).path}/privacy_policy.html');

  @override
  Future<String?> read() async {
    final file = await _file();
    return await file.exists() ? file.readAsString() : null;
  }

  /// Written aside and renamed, so a write cut short leaves the old copy.
  @override
  Future<void> write(String page) async {
    final file = await _file();
    final part = File('${file.path}.part');
    await part.writeAsString(page, flush: true);
    await part.rename(file.path);
  }
}

/// Fetches the hosted page.
abstract interface class PolicyFetcher {
  /// The page at [address], or throws.
  Future<String> fetch(Uri address);
}

/// [PolicyFetcher] over a plain HTTPS request: nothing but the request goes.
class HttpPolicyFetcher implements PolicyFetcher {
  /// Creates the fetcher.
  const HttpPolicyFetcher();

  static const Duration _limit = Duration(seconds: 8);
  static const int _largest = 512 * 1024;

  @override
  Future<String> fetch(Uri address) async {
    final client = HttpClient()..connectionTimeout = _limit;
    try {
      return await () async {
        final response = await (await client.getUrl(address)).close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('${response.statusCode}', uri: address);
        }
        final bytes = <int>[];
        await for (final chunk in response) {
          bytes.addAll(chunk);
          if (bytes.length > _largest) {
            throw HttpException('too large', uri: address);
          }
        }
        return utf8.decode(bytes);
      }().timeout(_limit);
    } finally {
      client.close(force: true);
    }
  }
}

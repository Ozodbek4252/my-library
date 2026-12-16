import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'release_info.dart';

/// Finds, downloads and installs the newest build from GitHub Releases.
class UpdateService {
  UpdateService({
    http.Client? client,
    required this.repo,
    Directory? cacheDir,
    this.idleTimeout = const Duration(seconds: 30),
  })  : _client = client ?? http.Client(),
        _cacheDir = cacheDir;

  final String repo;

  /// A download that sends nothing for this long is given up.
  final Duration idleTimeout;
  final http.Client _client;
  final Directory? _cacheDir;

  /// The newest release, or null when it cannot be read. Never throws: a bad
  /// network or a rate limit must not break the app.
  Future<ReleaseInfo?> fetchLatest() async {
    try {
      // A plain file attached to the release, not the GitHub API. The API
      // allows only 60 anonymous calls an hour for one internet address.
      final response = await _client
          .get(Uri.parse(
              'https://github.com/$repo/releases/latest/download/version.json'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic>) return null;
      return ReleaseInfo.tryParse(json);
    } catch (_) {
      return null;
    }
  }

  /// Saves the APK and reports progress from 0 to 1. A failed download
  /// deletes the partial file and throws.
  Future<File> download(
    ReleaseInfo release, {
    required void Function(double) onProgress,
  }) async {
    final base = _cacheDir ?? await getTemporaryDirectory();
    final folder = Directory('${base.path}/update')..createSync(recursive: true);
    final file = File('${folder.path}/shelf-${release.build}.apk');

    // A finished file of the right size is kept, so a reader who backed out of
    // the installer does not wait for the same download twice.
    if (file.existsSync()) {
      if (release.size > 0 && file.lengthSync() == release.size) {
        onProgress(1);
        return file;
      }
      file.deleteSync();
    }

    IOSink? sink;
    try {
      final response = await _client
          .send(http.Request('GET', release.apkUrl))
          .timeout(idleTimeout);
      if (response.statusCode != 200) {
        throw HttpException('Download failed (${response.statusCode})');
      }
      final total = response.contentLength ?? 0;
      var received = 0;
      sink = file.openWrite();
      await for (final chunk in response.stream.timeout(idleTimeout)) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }
      await sink.close();
      sink = null;
      // A connection that closes early must not reach the installer.
      if (release.size > 0 && received != release.size) {
        throw HttpException('Download ended early ($received of ${release.size})');
      }
      onProgress(1);
      return file;
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {}
      if (file.existsSync()) file.deleteSync();
      rethrow;
    }
  }

  /// Opens the Android install screen for the downloaded APK.
  Future<void> install(File apk) async {
    final result = await OpenFilex.open(
      apk.path,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      throw StateError(result.message);
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'release_info.dart';

/// Finds, downloads and installs the newest build from GitHub Releases.
class UpdateService {
  UpdateService({http.Client? client, required this.repo, Directory? cacheDir})
      : _client = client ?? http.Client(),
        _cacheDir = cacheDir;

  final String repo;
  final http.Client _client;
  final Directory? _cacheDir;

  /// The newest release, or null when it cannot be read. Never throws: a bad
  /// network or a rate limit must not break the app.
  Future<ReleaseInfo?> fetchLatest() async {
    try {
      final response = await _client.get(
        Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
        headers: const {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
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
    if (file.existsSync()) file.deleteSync();

    IOSink? sink;
    try {
      final response =
          await _client.send(http.Request('GET', release.apkUrl));
      if (response.statusCode != 200) {
        throw HttpException('Download failed (${response.statusCode})');
      }
      final total = response.contentLength ?? 0;
      var received = 0;
      sink = file.openWrite();
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }
      await sink.close();
      sink = null;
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

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/config.dart';
import '../../../core/providers.dart';
import '../../../data/update/release_info.dart';
import '../../../data/update/update_service.dart';

/// The version of the app that is running now.
class InstalledVersion {
  const InstalledVersion({required this.name, required this.build});

  final String name;
  final int build;
}

final installedVersionProvider = FutureProvider<InstalledVersion>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return InstalledVersion(
    name: info.version,
    build: int.tryParse(info.buildNumber) ?? 0,
  );
});

/// Updating by APK only works on Android. A provider so tests can turn it on.
final updateSupportedProvider = Provider<bool>((ref) => Platform.isAndroid);

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(repo: AppConfig.updateRepo),
);

sealed class UpdateState {
  const UpdateState();
}

class UpdateIdle extends UpdateState {
  const UpdateIdle();
}

class UpdateChecking extends UpdateState {
  const UpdateChecking();
}

class UpdateUpToDate extends UpdateState {
  const UpdateUpToDate();
}

class UpdateAvailable extends UpdateState {
  const UpdateAvailable(this.release);
  final ReleaseInfo release;
}

class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.release, this.progress);
  final ReleaseInfo release;
  final double progress;
}

/// [release] is set when the download failed, so the reader can try again.
class UpdateFailed extends UpdateState {
  const UpdateFailed([this.release]);
  final ReleaseInfo? release;
}

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

class UpdateController extends Notifier<UpdateState> {
  static const lastCheckKey = 'update_last_check';
  static const _interval = Duration(hours: 24);

  @override
  UpdateState build() => const UpdateIdle();

  /// Asks GitHub for the newest build. A [quiet] check never shows an error.
  Future<void> check({bool quiet = false}) async {
    if (state is UpdateChecking || state is UpdateDownloading) return;
    if (!quiet) state = const UpdateChecking();

    final latest = await ref.read(updateServiceProvider).fetchLatest();
    if (latest == null) {
      if (!quiet) state = const UpdateFailed();
      return;
    }

    // Saved only after an answer, so a bad network retries on the next start.
    await ref
        .read(preferencesProvider)
        .setInt(lastCheckKey, DateTime.now().millisecondsSinceEpoch);

    final installed = await ref.read(installedVersionProvider.future);
    state = latest.isNewerThan(installed.build)
        ? UpdateAvailable(latest)
        : const UpdateUpToDate();
  }

  /// The startup check: at most once a day.
  Future<void> checkIfDue() async {
    final last = ref.read(preferencesProvider).getInt(lastCheckKey);
    if (last != null) {
      final age = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(last),
      );
      if (age < _interval) return;
    }
    await check(quiet: true);
  }

  Future<void> downloadAndInstall() async {
    final current = state;
    final release = switch (current) {
      UpdateAvailable(:final release) => release,
      UpdateFailed(:final release) => release,
      _ => null,
    };
    if (release == null) return;

    final service = ref.read(updateServiceProvider);
    state = UpdateDownloading(release, 0);
    try {
      final apk = await service.download(
        release,
        onProgress: (p) => state = UpdateDownloading(release, p),
      );
      await service.install(apk);
      // The installer is open. If the reader backs out, they can tap again.
      state = UpdateAvailable(release);
    } catch (_) {
      state = UpdateFailed(release);
    }
  }
}

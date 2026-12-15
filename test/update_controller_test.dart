import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_library/core/providers.dart';
import 'package:my_library/data/update/release_info.dart';
import 'package:my_library/data/update/update_service.dart';
import 'package:my_library/features/profile/application/update_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

ReleaseInfo release(int build) => ReleaseInfo(
  versionName: '1.0.0',
  build: build,
  notes: 'Notes',
  apkUrl: Uri.parse('https://x/app.apk'),
);

class FakeUpdateService implements UpdateService {
  FakeUpdateService({this.latest, this.downloadError});

  final ReleaseInfo? latest;
  final Object? downloadError;
  int fetches = 0;
  int installs = 0;

  @override
  String get repo => 'a/b';

  @override
  Duration get idleTimeout => Duration.zero;

  @override
  Future<ReleaseInfo?> fetchLatest() async {
    fetches++;
    return latest;
  }

  @override
  Future<File> download(
    ReleaseInfo r, {
    required void Function(double) onProgress,
  }) async {
    onProgress(.5);
    if (downloadError != null) throw downloadError!;
    onProgress(1);
    return File('x.apk');
  }

  @override
  Future<void> install(File apk) async => installs++;
}

void main() {
  Future<(ProviderContainer, FakeUpdateService)> setup({
    ReleaseInfo? latest,
    int installed = 2,
    Object? downloadError,
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final preferences = await SharedPreferences.getInstance();
    final service = FakeUpdateService(
      latest: latest,
      downloadError: downloadError,
    );
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        updateServiceProvider.overrideWithValue(service),
        installedVersionProvider.overrideWith(
          (ref) async => InstalledVersion(name: '1.0.0', build: installed),
        ),
      ],
    );
    addTearDown(container.dispose);
    return (container, service);
  }

  UpdateController controller(ProviderContainer c) =>
      c.read(updateControllerProvider.notifier);
  UpdateState state(ProviderContainer c) => c.read(updateControllerProvider);

  test('a newer release makes an update available', () async {
    final (c, _) = await setup(latest: release(3));
    await controller(c).check();
    expect(state(c), isA<UpdateAvailable>());
  });

  test('the same or an older release means up to date', () async {
    final (c, _) = await setup(latest: release(2));
    await controller(c).check();
    expect(state(c), isA<UpdateUpToDate>());

    final (c2, _) = await setup(latest: release(1));
    await controller(c2).check();
    expect(state(c2), isA<UpdateUpToDate>());
  });

  test('a failed manual check says so', () async {
    final (c, _) = await setup(latest: null);
    await controller(c).check();
    expect(state(c), isA<UpdateFailed>());
  });

  test('a failed quiet check stays silent', () async {
    final (c, _) = await setup(latest: null);
    await controller(c).check(quiet: true);
    expect(state(c), isA<UpdateIdle>());
  });

  test('checkIfDue skips a check made less than 24 hours ago', () async {
    final recent = DateTime.now()
        .subtract(const Duration(hours: 3))
        .millisecondsSinceEpoch;
    final (c, service) = await setup(
      latest: release(3),
      prefs: {'update_last_check': recent},
    );
    await controller(c).checkIfDue();
    expect(service.fetches, 0);
  });

  test(
    'checkIfDue checks when the last check is old, and remembers it',
    () async {
      final old = DateTime.now()
          .subtract(const Duration(hours: 30))
          .millisecondsSinceEpoch;
      final (c, service) = await setup(
        latest: release(3),
        prefs: {'update_last_check': old},
      );
      await controller(c).checkIfDue();
      expect(service.fetches, 1);
      expect(state(c), isA<UpdateAvailable>());
      expect(
        c.read(preferencesProvider).getInt('update_last_check')! > old,
        isTrue,
      );
    },
  );

  test(
    'downloadAndInstall reports progress then opens the installer',
    () async {
      final (c, service) = await setup(latest: release(3));
      await controller(c).check();
      final seen = <UpdateState>[];
      c.listen(updateControllerProvider, (_, next) => seen.add(next));
      await controller(c).downloadAndInstall();
      expect(
        seen.whereType<UpdateDownloading>().map((s) => s.progress),
        contains(.5),
      );
      expect(service.installs, 1);
    },
  );

  test('a failed download gives UpdateFailed and allows a retry', () async {
    final (c, service) = await setup(
      latest: release(3),
      downloadError: const SocketException('cut'),
    );
    await controller(c).check();
    await controller(c).downloadAndInstall();
    final failed = state(c);
    expect(failed, isA<UpdateFailed>());
    expect((failed as UpdateFailed).release!.build, 3);
    expect(service.installs, 0);

    await controller(c).downloadAndInstall();
    expect(state(c), isA<UpdateFailed>());
  });
}

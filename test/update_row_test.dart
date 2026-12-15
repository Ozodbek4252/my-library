import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_library/core/providers.dart';
import 'package:my_library/data/local/database.dart';
import 'package:my_library/data/update/release_info.dart';
import 'package:my_library/data/update/update_service.dart';
import 'package:my_library/features/profile/application/update_controller.dart';
import 'package:my_library/features/profile/presentation/profile_screen.dart';
import 'package:my_library/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Service implements UpdateService {
  _Service(this.latest);
  final ReleaseInfo? latest;

  @override
  String get repo => 'a/b';

  @override
  Duration get idleTimeout => Duration.zero;
  @override
  Future<ReleaseInfo?> fetchLatest() async => latest;
  @override
  Future<File> download(
    ReleaseInfo r, {
    required void Function(double) onProgress,
  }) async => File('x.apk');
  @override
  Future<void> install(File apk) async {}
}

/// The Check for updates row in Profile: shown on Android only, and it opens
/// a sheet with the new version and its notes when a newer build exists.
void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureIndexes();
    SharedPreferences.setMockInitialValues({'onboarding_complete': true});
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(() => db.close());

  Future<void> pumpProfile(
    WidgetTester tester, {
    bool supported = true,
    ReleaseInfo? latest,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          updateSupportedProvider.overrideWithValue(supported),
          updateServiceProvider.overrideWithValue(_Service(latest)),
          installedVersionProvider.overrideWith(
            (ref) async => const InstalledVersion(name: '1.0.0', build: 1),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the row is hidden when updates are not supported', (
    tester,
  ) async {
    await pumpProfile(tester, supported: false);
    final l10n = await AppL10n.delegate.load(const Locale('en'));
    expect(find.text(l10n.updateCheck), findsNothing);
    await teardown(tester);
  });

  testWidgets('a newer release opens a sheet with version, notes and Update', (
    tester,
  ) async {
    await pumpProfile(
      tester,
      latest: ReleaseInfo(
        versionName: '1.0.0',
        build: 2,
        notes: 'Brand new shelves',
        apkUrl: Uri.parse('https://x/app.apk'),
      ),
    );
    final l10n = await AppL10n.delegate.load(const Locale('en'));

    await tester.ensureVisible(find.text(l10n.updateCheck));
    await tester.pump();
    await tester.tap(find.text(l10n.updateCheck));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text('Brand new shelves'), findsOneWidget);
    expect(find.text(l10n.updateButton), findsOneWidget);
    await teardown(tester);
  });

  testWidgets("a failed check says so", (tester) async {
    await pumpProfile(tester, latest: null);
    final l10n = await AppL10n.delegate.load(const Locale('en'));

    await tester.ensureVisible(find.text(l10n.updateCheck));
    await tester.pump();
    await tester.tap(find.text(l10n.updateCheck));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text(l10n.updateFailed), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await teardown(tester);
  });

  testWidgets('the same build says the app is up to date', (tester) async {
    await pumpProfile(
      tester,
      latest: ReleaseInfo(
        versionName: '1.0.0',
        build: 1,
        notes: '',
        apkUrl: Uri.parse('https://x/app.apk'),
      ),
    );
    final l10n = await AppL10n.delegate.load(const Locale('en'));

    await tester.ensureVisible(find.text(l10n.updateCheck));
    await tester.pump();
    await tester.tap(find.text(l10n.updateCheck));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text(l10n.updateUpToDate), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await teardown(tester);
  });
}

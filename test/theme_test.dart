import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_library/app.dart';
import 'package:my_library/core/providers.dart';
import 'package:my_library/core/settings.dart';
import 'package:my_library/core/theme/tokens.dart';
import 'package:my_library/core/widgets/bottom_nav.dart';
import 'package:my_library/data/local/database.dart';
import 'package:my_library/data/seed/seeder.dart';
import 'package:my_library/features/profile/presentation/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;

  setUpAll(initializeDateFormatting);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureIndexes();
    await Seeder(db).seed();
    SharedPreferences.setMockInitialValues({'onboarding_complete': true});
    prefs = await SharedPreferences.getInstance();
    AppColors.isDark = false;
  });

  tearDown(() async {
    AppColors.isDark = false;
    await db.close();
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('the theme is light until the reader chooses', () {
    expect(container().read(settingsProvider).themeMode, AppThemeMode.light);
  });

  test('the chosen theme is remembered', () async {
    await container()
        .read(settingsProvider.notifier)
        .setThemeMode(AppThemeMode.dark);
    expect(container().read(settingsProvider).themeMode, AppThemeMode.dark);
  });

  test('dark text stays readable on dark surfaces', () {
    AppColors.isDark = true;
    for (final surface in [
      AppColors.paper,
      AppColors.paperRaised,
      AppColors.paperSunken,
    ]) {
      expect(surface.computeLuminance(), lessThan(.05));
      expect(contrast(AppColors.ink, surface), greaterThan(7));
      expect(contrast(AppColors.inkBody, surface), greaterThan(4.5));
      expect(contrast(AppColors.muted, surface), greaterThan(4.5));
      expect(contrast(AppColors.inkSoft, surface), greaterThan(4.5));
      expect(contrast(AppColors.accent, surface), greaterThan(3));
      for (final bar in AppColors.chart) {
        expect(contrast(bar, surface), greaterThan(2));
      }
    }
    expect(contrast(AppColors.successFg, AppColors.successBg),
        greaterThan(4.5));
    expect(contrast(AppColors.progressFg, AppColors.progressBg),
        greaterThan(4.5));
  });

  group('the running app', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    Future<void> start(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
        ],
        child: const BookCollectionApp(),
      ));
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Color titleColor(WidgetTester tester, String title) => tester
        .widget<RichText>(find
            .descendant(
              of: find.text(title).first,
              matching: find.byType(RichText),
            )
            .first)
        .text
        .style!
        .color!;

    testWidgets('choosing Dark and Light in Profile recolours the screen',
        (tester) async {
      await start(tester);
      await tester.tap(find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Profile'),
      ));
      await settle(tester);
      final light = titleColor(tester, 'Profile');

      Future<void> choose(String option) async {
        await tester.scrollUntilVisible(
          find.text('Appearance'),
          300,
          scrollable: find
              .descendant(
                of: find.byType(ProfileScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(find.text('Appearance'));
        await tester.pump();
        await tester.tap(find.text('Appearance'));
        await settle(tester);
        await tester.tap(find.text(option).last);
        await settle(tester);
        await tester.drag(find.byType(ProfileScreen), const Offset(0, 2000));
        await settle(tester);
      }

      await choose('Dark');
      expect(AppColors.isDark, isTrue);
      expect(titleColor(tester, 'Profile'), isNot(light));

      await choose('Light');
      expect(titleColor(tester, 'Profile'), light);
      await stop(tester);
    });

    testWidgets('System follows the phone, also while the app is open',
        (tester) async {
      await prefs.setString('app_theme', 'system');
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(
          tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await start(tester);
      expect(AppColors.isDark, isTrue);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await settle(tester);
      expect(AppColors.isDark, isFalse);
      await stop(tester);
    });
  });
}

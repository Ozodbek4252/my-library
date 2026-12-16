import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/settings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/tokens.dart';
import 'core/utils/formatting.dart';
import 'l10n/app_localizations.dart';

class BookCollectionApp extends ConsumerWidget {
  const BookCollectionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider.select((s) => s.language));

    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));
    final dark = themeMode.isDark(MediaQuery.platformBrightnessOf(context));
    if (dark != AppColors.isDark) {
      AppColors.isDark = dark;
      // Colours are read while building, and many widgets are const, so
      // every one below has to be told to build again. State is kept. The
      // tree cannot be walked during a build, so this runs right after it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.visitChildElements(_rebuild);
      });
    }

    // Dates and numbers follow the interface language. Set here rather than
    // inside [Fmt] so there is one place where the language is decided.
    Fmt.locale = language.code;

    return MaterialApp.router(
      onGenerateTitle: (context) => AppL10n.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      locale: language.locale,
      localizationsDelegates: AppL10n.localizationsDelegates,
      supportedLocales: AppL10n.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        // The design is drawn against a fixed type scale; ignore very large
        // system text scaling so headers and covers keep their proportions,
        // while still honouring moderate accessibility settings.
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final icons = dark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: icons,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: AppColors.paper,
            systemNavigationBarIconBrightness: icons,
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale.clamp(1.0, 1.3)),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }

  static void _rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_rebuild);
  }
}

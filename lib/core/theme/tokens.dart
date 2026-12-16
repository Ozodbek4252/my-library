import 'package:flutter/material.dart';

/// Design tokens from the Book Collection handoff.
/// All values are taken from the design spec — do not invent new ones.
///
/// Each token has a light and a dark value. [AppColors.isDark] picks one, and
/// the app rebuilds every widget when it changes. Tokens are therefore not
/// constants, except the ones for scenes that are dark in both themes.
abstract final class AppColors {
  static bool isDark = false;

  static Color _pick(int light, int dark) => Color(isDark ? dark : light);

  // Surfaces
  static Color get paper => _pick(0xFFF7F3EB, 0xFF15130F);
  static Color get paperRaised => _pick(0xFFFCFAF5, 0xFF1F1C17);
  static Color get paperSunken => _pick(0xFFF1EADC, 0xFF100E0B);
  static Color get paperChip => _pick(0xFFEFE9DB, 0xFF2A261F);
  static Color get desk => _pick(0xFFE4DED2, 0xFF0C0B09);

  // Text
  static Color get ink => _pick(0xFF1A1714, 0xFFF2ECE0);
  static Color get ink2 => _pick(0xFF2A251F, 0xFFE4DDD0);
  static Color get inkBody => _pick(0xFF4A443C, 0xFFCFC7B9);
  static Color get muted => _pick(0xFF7A7167, 0xFFA89F92);
  static Color get muted2 => _pick(0xFF8A8177, 0xFF978E82);
  static Color get faint => _pick(0xFFA0968A, 0xFF827A6F);
  static Color get faintest => _pick(0xFFB4AA9C, 0xFF6E675D);
  static Color get chevron => _pick(0xFFC0B6A6, 0xFF625B52);

  // Lines
  static Color get rule => _pick(0xFFE7E0D2, 0xFF2E2A23);
  static Color get ruleStrong => _pick(0xFFE0D8C9, 0xFF38332B);
  static Color get ruleInner => _pick(0xFFEFE8DA, 0xFF28241E);
  static Color get dashed => _pick(0xFFCFC5B4, 0xFF4A443A);

  // Accent (rust)
  static Color get accent => _pick(0xFF8A3B2C, 0xFFD9745F);
  static Color get accentDark => _pick(0xFF6E2C20, 0xFFC0604C);
  static Color get accentWash => _pick(0xFFFBF1EE, 0xFF2A1A16);
  static Color get accentWashStrong => _pick(0xFFF3E2DC, 0xFF3A231D);
  static Color get accentBorder => _pick(0xFFE3CBC4, 0xFF55342C);

  // Status
  static Color get successBg => _pick(0xFFE7EDE4, 0xFF1E2A1D);
  static Color get successFg => _pick(0xFF3B5C3F, 0xFFA9CBA5);
  static Color get successBorder => _pick(0xFFCDDAC6, 0xFF35472F);
  static Color get successInk => _pick(0xFF294229, 0xFFC9E0C5);
  static Color get progressBg => _pick(0xFFF5E7D3, 0xFF33280F);
  static Color get progressFg => _pick(0xFF7A5B33, 0xFFE0BC82);

  // Highlight (scanned / attention)
  static const highlight = Color(0xFFD9A87C);
  static const highlightBright = Color(0xFFE9C79A);
  static Color get highlightWash => _pick(0xFFFBF4E9, 0xFF2A2316);
  static Color get highlightBorder => _pick(0xFFEBDCC5, 0xFF4A3E28);

  // Stars
  static const star = Color(0xFFB9873F);
  static Color get starEmpty => _pick(0xFFDCD3C2, 0xFF423C32);

  // Dark scenes
  static const darkScene = Color(0xFF100E0C);
  static const onboardingBg = Color(0xFF1E1B17);
  static const onboardingText = Color(0xFFF5EEE1);
  static const onboardingSub = Color(0xFFA79C8D);

  // Shades used by single widgets
  static Color get inkSoft => _pick(0xFF5A5248, 0xFFBDB4A5);
  static Color get inkMid => _pick(0xFF6B635A, 0xFFB2A99B);
  static Color get noteInk => _pick(0xFF332E28, 0xFFDDD5C7);
  static Color get navBg => _pick(0xEDF7F3EB, 0xED15130F);
  static Color get navBorder => _pick(0xFFE4DCCC, 0xFF2E2A23);
  static Color get badgeBg => _pick(0xEBF7F3EB, 0xEB1F1C17);
  static Color get segmentTrack => _pick(0xFFEBE4D7, 0xFF2A261F);
  static Color get shimmerBase => _pick(0xFFEAE3D6, 0xFF25211B);
  static Color get shimmerShine => _pick(0xFFF3EDE2, 0xFF302B23);
  static Color get pillMutedBg => _pick(0xFFEEE9E4, 0xFF26231D);
  static Color get pillMutedFg => _pick(0xFF8A7F74, 0xFF9C9387);
  static Color get seriesBg => _pick(0xFFEFE7D8, 0xFF2F2818);
  static Color get seriesFg => _pick(0xFF7A6136, 0xFFD6B77C);
  static Color get noticeInk => _pick(0xFF6B5B3E, 0xFFCDBB94);
  static Color get noticeAccent => _pick(0xFF8A6B3A, 0xFFC9A366);
  static Color get toastCheck => _pick(0xFFB5D0A8, 0xFF3B5C3F);

  // Fixed: for content on surfaces that are dark in both themes.
  static const onScene = Color(0xFFF7F3EB);
  static const sceneInk = Color(0xFF1A1714);

  // Chart palette
  static List<Color> get chart => [
        _pick(0xFF2A2521, 0xFFE4DDD0),
        _pick(0xFF8A3B2C, 0xFFD9745F),
        _pick(0xFF8A6B3A, 0xFFC9A366),
        _pick(0xFFB9AE9C, 0xFF7C7364),
      ];
  static Color get barDefault => _pick(0xFFC4BAA6, 0xFF5A5246);
  static Color get barBest => ink;
  static Color get barEmpty => _pick(0xFFEAE3D6, 0xFF2A261F);

  /// Cover placeholder palette: (background, foreground).
  static const coverPalette = <(Color, Color)>[
    (Color(0xFF1F1D1A), Color(0xFFE8DCC8)),
    (Color(0xFFE4DCC6), Color(0xFF241F19)),
    (Color(0xFF2F4A3C), Color(0xFFE5DDCB)),
    (Color(0xFF7A2E2E), Color(0xFFF0E4D2)),
    (Color(0xFF4B2E5A), Color(0xFFEADFEA)),
    (Color(0xFF4A5D3A), Color(0xFFEDE6D2)),
    (Color(0xFF6B5B3E), Color(0xFFF2E9D6)),
    (Color(0xFFD9C48A), Color(0xFF2A2418)),
    (Color(0xFF8A3B2C), Color(0xFFF4E6D6)),
    (Color(0xFFC9532F), Color(0xFFFBEEDD)),
    (Color(0xFF26364F), Color(0xFFDFE4EA)),
    (Color(0xFFB08A4E), Color(0xFF2A2114)),
  ];
}

abstract final class AppRadius {
  static const cover = 3.0;
  static const thumb = 2.0;
  static const pill = 7.0;
  static const chip = 9.0;
  static const input = 11.0;
  static const button = 13.0;
  static const card = 14.0;
  static const dialog = 20.0;
  static const sheet = 26.0;
  static const sheetSmall = 24.0;
}

abstract final class AppSpacing {
  /// Horizontal padding used on every screen.
  static const screenH = 22.0;
  static const screenTop = 60.0;
  /// Bottom padding on screens that sit behind the bottom nav.
  static const navClearance = 112.0;
  /// Bottom padding on modal-style screens (no nav).
  static const modalBottom = 40.0;
  static const navHeight = 88.0;
}

abstract final class AppShadows {
  static const coverGrid = [
    BoxShadow(color: Color(0x331A1714), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x211A1714), blurRadius: 16, offset: Offset(0, 6)),
  ];
  static const coverLarge = [
    BoxShadow(color: Color(0x73000000), blurRadius: 22, offset: Offset(0, 6)),
  ];
  static const thumb = [
    BoxShadow(color: Color(0x2E1A1714), blurRadius: 3, offset: Offset(0, 1)),
  ];
  static const scanFab = [
    BoxShadow(color: Color(0x471A1714), blurRadius: 10, offset: Offset(0, 3)),
  ];
  static const dialog = [
    BoxShadow(color: Color(0x660C0A08), blurRadius: 50, offset: Offset(0, 20)),
  ];
  static const toast = [
    BoxShadow(color: Color(0x520C0A08), blurRadius: 30, offset: Offset(0, 10)),
  ];
  static const segmentedThumb = [
    BoxShadow(color: Color(0x1F1A1714), blurRadius: 2, offset: Offset(0, 1)),
  ];
}

abstract final class AppMotion {
  static const sheetCurve = Cubic(.2, .8, .3, 1);
  static const sheet = Duration(milliseconds: 300);
  static const rise = Duration(milliseconds: 230);
  static const scanline = Duration(milliseconds: 1600);
  static const pulse = Duration(milliseconds: 1100);
  static const shimmer = Duration(milliseconds: 1300);
  static const toastLife = Duration(milliseconds: 2400);
}

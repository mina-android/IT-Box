// lib/theme/app_theme.dart
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared motion tokens — single disciplined curve across the entire app.
const Curve kTechnicalCurve = Cubic(0.22, 1.0, 0.36, 1.0);
const Duration kTechnicalFast = Duration(milliseconds: 160);
const Duration kTechnicalMedium = Duration(milliseconds: 220);
const Duration kTechnicalSlow = Duration(milliseconds: 320);

/// Curated monochrome neutral ramp definitions.
enum NeutralRampKey { graphite, ink, warm }

const Map<String, String> kNeutralRampLabels = {
  'graphite': 'Graphite',
  'ink': 'Ink',
  'warm': 'Warm Anodized',
};

const Map<String, String> kNeutralRampDescriptions = {
  'graphite': 'Pure neutral grey engineered for long operational shifts',
  'ink': 'Deep midnight-slate neutrals tuned for technical datasheets',
  'warm': 'Low-fatigue warm charcoal and bone-white hardware tones',
};

const Set<String> kValidNeutralRamps = {'graphite', 'ink', 'warm'};

/// Complete zero-slop monochrome design token palette attached via ThemeExtension.
class TechnicalPalette extends ThemeExtension<TechnicalPalette> {
  final Color deepest;
  final Color background;
  final Color card;
  final Color raised;
  final Color hairline;
  final Color hairlineStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primaryFill;
  final Color primaryOnFill;
  final Color barMuted;
  final Color barActive;
  final Color positive;
  final Color negative;
  final Color caution;
  final bool isLight;
  final bool isAmoled;

  const TechnicalPalette({
    required this.deepest,
    required this.background,
    required this.card,
    required this.raised,
    required this.hairline,
    required this.hairlineStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primaryFill,
    required this.primaryOnFill,
    required this.barMuted,
    required this.barActive,
    required this.positive,
    required this.negative,
    required this.caution,
    required this.isLight,
    this.isAmoled = false,
  });

  static TechnicalPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<TechnicalPalette>();
    if (ext != null) {
      return ext;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? graphiteDark : graphiteLight;
  }

  // ── Graphite Ramp ──────────────────────────────────────────────────────────
  static const TechnicalPalette graphiteDark = TechnicalPalette(
    deepest: Color(0xFF0F0F10),
    background: Color(0xFF141415),
    card: Color(0xFF19191B),
    raised: Color(0xFF232325),
    hairline: Color(0x1FEDEDED),
    hairlineStrong: Color(0x33EDEDED),
    textPrimary: Color(0xFFF2F2F4),
    textSecondary: Color(0xFFB8B8BF),
    textMuted: Color(0xFF9A9AA2),
    primaryFill: Color(0xFFF2F2F4),
    primaryOnFill: Color(0xFF141415),
    barMuted: Color(0xFF2B2B2E),
    barActive: Color(0xFFF2F2F4),
    positive: Color(0xFF4CC38A),
    negative: Color(0xFFE5484D),
    caution: Color(0xFFD99B26),
    isLight: false,
  );

  static const TechnicalPalette graphiteAmoled = TechnicalPalette(
    deepest: Color(0xFF000000),
    background: Color(0xFF000000),
    card: Color(0xFF101012),
    raised: Color(0xFF1A1A1E),
    hairline: Color(0x21F2F2F5),
    hairlineStrong: Color(0x38F2F2F5),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFB8B8BF),
    textMuted: Color(0xFF9A9AA2),
    primaryFill: Color(0xFFF5F5F7),
    primaryOnFill: Color(0xFF000000),
    barMuted: Color(0xFF222226),
    barActive: Color(0xFFF5F5F7),
    positive: Color(0xFF4CC38A),
    negative: Color(0xFFE5484D),
    caution: Color(0xFFD99B26),
    isLight: false,
    isAmoled: true,
  );

  static const TechnicalPalette graphiteLight = TechnicalPalette(
    deepest: Color(0xFFF4F4F5),
    background: Color(0xFFFAFAFA),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFF4F4F5),
    hairline: Color(0x1D171717),
    hairlineStrong: Color(0x33171717),
    textPrimary: Color(0xFF121212),
    textSecondary: Color(0xFF404040),
    textMuted: Color(0xFF595959),
    primaryFill: Color(0xFF121212),
    primaryOnFill: Color(0xFFFFFFFF),
    barMuted: Color(0xFFE4E4E7),
    barActive: Color(0xFF121212),
    positive: Color(0xFF15803D),
    negative: Color(0xFFDC2626),
    caution: Color(0xFFB45309),
    isLight: true,
  );

  // ── Ink Ramp ───────────────────────────────────────────────────────────────
  static const TechnicalPalette inkDark = TechnicalPalette(
    deepest: Color(0xFF07080D),
    background: Color(0xFF0B0D14),
    card: Color(0xFF11141C),
    raised: Color(0xFF1A1E28),
    hairline: Color(0x1FEEF0F5),
    hairlineStrong: Color(0x33EEF0F5),
    textPrimary: Color(0xFFF2F4F8),
    textSecondary: Color(0xFFBCC2D0),
    textMuted: Color(0xFF959DB0),
    primaryFill: Color(0xFFF2F4F8),
    primaryOnFill: Color(0xFF0B0D14),
    barMuted: Color(0xFF1F2433),
    barActive: Color(0xFFF2F4F8),
    positive: Color(0xFF4CC38A),
    negative: Color(0xFFE5484D),
    caution: Color(0xFFD99B26),
    isLight: false,
  );

  static const TechnicalPalette inkAmoled = TechnicalPalette(
    deepest: Color(0xFF000000),
    background: Color(0xFF000000),
    card: Color(0xFF0D1017),
    raised: Color(0xFF161B26),
    hairline: Color(0x21EEF0F5),
    hairlineStrong: Color(0x38EEF0F5),
    textPrimary: Color(0xFFF2F4F8),
    textSecondary: Color(0xFFBCC2D0),
    textMuted: Color(0xFF959DB0),
    primaryFill: Color(0xFFF2F4F8),
    primaryOnFill: Color(0xFF000000),
    barMuted: Color(0xFF1C2130),
    barActive: Color(0xFFF2F4F8),
    positive: Color(0xFF4CC38A),
    negative: Color(0xFFE5484D),
    caution: Color(0xFFD99B26),
    isLight: false,
    isAmoled: true,
  );

  static const TechnicalPalette inkLight = TechnicalPalette(
    deepest: Color(0xFFECEFF4),
    background: Color(0xFFF5F7FA),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFECEFF4),
    hairline: Color(0x1D111827),
    hairlineStrong: Color(0x33111827),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF374151),
    textMuted: Color(0xFF525B6E),
    primaryFill: Color(0xFF0F172A),
    primaryOnFill: Color(0xFFFFFFFF),
    barMuted: Color(0xFFDCE2EC),
    barActive: Color(0xFF0F172A),
    positive: Color(0xFF15803D),
    negative: Color(0xFFDC2626),
    caution: Color(0xFFB45309),
    isLight: true,
  );

  // ── Warm Anodized Ramp ─────────────────────────────────────────────────────
  static const TechnicalPalette warmDark = TechnicalPalette(
    deepest: Color(0xFF12110F),
    background: Color(0xFF161513),
    card: Color(0xFF1C1A18),
    raised: Color(0xFF262421),
    hairline: Color(0x1FEFE9DE),
    hairlineStrong: Color(0x33EFE9DE),
    textPrimary: Color(0xFFF4EFE6),
    textSecondary: Color(0xFFC1BAB0),
    textMuted: Color(0xFFA29B90),
    primaryFill: Color(0xFFF4EFE6),
    primaryOnFill: Color(0xFF161513),
    barMuted: Color(0xFF2E2B27),
    barActive: Color(0xFFF4EFE6),
    positive: Color(0xFF4CC38A),
    negative: Color(0xFFE5484D),
    caution: Color(0xFFD99B26),
    isLight: false,
  );

  static const TechnicalPalette warmAmoled = TechnicalPalette(
    deepest: Color(0xFF000000),
    background: Color(0xFF000000),
    card: Color(0xFF12110F),
    raised: Color(0xFF1D1B18),
    hairline: Color(0x21EFE9DE),
    hairlineStrong: Color(0x38EFE9DE),
    textPrimary: Color(0xFFF4EFE6),
    textSecondary: Color(0xFFC1BAB0),
    textMuted: Color(0xFFA29B90),
    primaryFill: Color(0xFFF4EFE6),
    primaryOnFill: Color(0xFF000000),
    barMuted: Color(0xFF262420),
    barActive: Color(0xFFF4EFE6),
    positive: Color(0xFF4CC38A),
    negative: Color(0xFFE5484D),
    caution: Color(0xFFD99B26),
    isLight: false,
    isAmoled: true,
  );

  static const TechnicalPalette warmLight = TechnicalPalette(
    deepest: Color(0xFFEFE9DF),
    background: Color(0xFFF7F4EE),
    card: Color(0xFFFDFBF7),
    raised: Color(0xFFEFE9DF),
    hairline: Color(0x1D1F1B16),
    hairlineStrong: Color(0x331F1B16),
    textPrimary: Color(0xFF1A1612),
    textSecondary: Color(0xFF463F36),
    textMuted: Color(0xFF5E564C),
    primaryFill: Color(0xFF1A1612),
    primaryOnFill: Color(0xFFFDFBF7),
    barMuted: Color(0xFFE2DACE),
    barActive: Color(0xFF1A1612),
    positive: Color(0xFF15803D),
    negative: Color(0xFFDC2626),
    caution: Color(0xFFB45309),
    isLight: true,
  );

  static TechnicalPalette resolve({
    required String ramp,
    required bool dark,
    bool amoled = false,
  }) {
    final key = kValidNeutralRamps.contains(ramp) ? ramp : 'graphite';
    switch (key) {
      case 'ink':
        if (!dark) {
          return inkLight;
        }
        return amoled ? inkAmoled : inkDark;
      case 'warm':
        if (!dark) {
          return warmLight;
        }
        return amoled ? warmAmoled : warmDark;
      default:
        if (!dark) {
          return graphiteLight;
        }
        return amoled ? graphiteAmoled : graphiteDark;
    }
  }

  /// Neutral border color helper.
  Color borderColor({bool strong = false}) => strong ? hairlineStrong : hairline;

  /// Soft neutral shadow solely for floating overlays (dock, sheets). Zero shadow on dark cards.
  List<BoxShadow> get floatingShadow {
    if (isLight) {
      return const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 3,
          offset: Offset(0, 1),
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x73000000),
        blurRadius: 24,
        offset: Offset(0, 10),
      ),
    ];
  }

  @override
  TechnicalPalette copyWith({
    Color? deepest,
    Color? background,
    Color? card,
    Color? raised,
    Color? hairline,
    Color? hairlineStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primaryFill,
    Color? primaryOnFill,
    Color? barMuted,
    Color? barActive,
    Color? positive,
    Color? negative,
    Color? caution,
    bool? isLight,
    bool? isAmoled,
  }) {
    return TechnicalPalette(
      deepest: deepest ?? this.deepest,
      background: background ?? this.background,
      card: card ?? this.card,
      raised: raised ?? this.raised,
      hairline: hairline ?? this.hairline,
      hairlineStrong: hairlineStrong ?? this.hairlineStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primaryFill: primaryFill ?? this.primaryFill,
      primaryOnFill: primaryOnFill ?? this.primaryOnFill,
      barMuted: barMuted ?? this.barMuted,
      barActive: barActive ?? this.barActive,
      positive: positive ?? this.positive,
      negative: negative ?? this.negative,
      caution: caution ?? this.caution,
      isLight: isLight ?? this.isLight,
      isAmoled: isAmoled ?? this.isAmoled,
    );
  }

  @override
  TechnicalPalette lerp(ThemeExtension<TechnicalPalette>? other, double t) {
    if (other is! TechnicalPalette) {
      return this;
    }
    return TechnicalPalette(
      deepest: Color.lerp(deepest, other.deepest, t)!,
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      hairlineStrong: Color.lerp(hairlineStrong, other.hairlineStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      primaryFill: Color.lerp(primaryFill, other.primaryFill, t)!,
      primaryOnFill: Color.lerp(primaryOnFill, other.primaryOnFill, t)!,
      barMuted: Color.lerp(barMuted, other.barMuted, t)!,
      barActive: Color.lerp(barActive, other.barActive, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
      isAmoled: t < 0.5 ? isAmoled : other.isAmoled,
    );
  }
}

/// Unified color accessors (monochrome neutral chrome + toned semantic data dots).
class AppColors {
  // Light neutrals
  static const Color lightBg = Color(0xFFFAFAFA);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF4F4F5);
  static const Color lightPrimary = Color(0xFF171717);
  static const Color lightBorder = Color(0x14171717);

  // Dark neutrals
  static const Color darkBg = Color(0xFF141415);
  static const Color darkCard = Color(0xFF19191B);
  static const Color darkSurface = Color(0xFF232325);
  static const Color darkPrimary = Color(0xFFEDEDED);
  static const Color darkBorder = Color(0x14EDEDED);

  // Neutral primary alias
  static const Color primary = Color(0xFF171717);

  // Toned semantic status colors (ONLY for tiny status dots & short semantic data labels)
  static const Color good = Color(0xFF4CC38A);
  static const Color fair = Color(0xFFD99B26);
  static const Color poor = Color(0xFFE5484D);
  static const Color borrowed = Color(0xFFD99B26);
  static const Color available = Color(0xFF4CC38A);

  // Neutralized category aliases (zero rainbow chrome across legacy call sites)
  static const Color laptopColor = Color(0xFFA1A1A6);
  static const Color networkColor = Color(0xFFA1A1A6);
  static const Color printerColor = Color(0xFFA1A1A6);
  static const Color electronicColor = Color(0xFFA1A1A6);
  static const Color employeeColor = Color(0xFFA1A1A6);
  static const Color expenseColor = Color(0xFFA1A1A6);
  static const Color billColor = Color(0xFFA1A1A6);
  static const Color subscriptionColor = Color(0xFFA1A1A6);
  static const Color vendorColor = Color(0xFFA1A1A6);

  /// Returns context-aware card surface color respecting the active neutral ramp & AMOLED.
  static Color cardSurface(BuildContext context) {
    return TechnicalPalette.of(context).card;
  }

  /// Returns context-aware subtle border color.
  static Color borderColor(BuildContext context, {bool strong = false}) {
    return TechnicalPalette.of(context).borderColor(strong: strong);
  }
}

// ── Legacy map kept ONLY for clean fallback in any external callers ──────────
const Map<String, Color> kNeutralRampPreviews = {
  'graphite': Color(0xFF141415),
  'ink': Color(0xFF0B0D14),
  'warm': Color(0xFF161513),
};

// ── Fonts (all 10 retained; default is 'space_grotesk') ──────────────────────
const Map<String, String> kFonts = {
  'space_grotesk': 'Space Grotesk',
  'default': 'System Default',
  'plus_jakarta_sans': 'Plus Jakarta Sans',
  'dm_sans': 'DM Sans',
  'inter': 'Inter',
  'nunito_sans': 'Nunito Sans',
  'outfit': 'Outfit',
  'sora': 'Sora',
  'poppins': 'Poppins',
  'nunito': 'Nunito',
  'jetbrains_mono': 'JetBrains Mono',
};

TextTheme _applyFont(String font, TextTheme base) {
  switch (font) {
    case 'space_grotesk':
      return GoogleFonts.spaceGroteskTextTheme(base);
    case 'plus_jakarta_sans':
      return GoogleFonts.plusJakartaSansTextTheme(base);
    case 'dm_sans':
      return GoogleFonts.dmSansTextTheme(base);
    case 'inter':
      return GoogleFonts.interTextTheme(base);
    case 'nunito_sans':
      return GoogleFonts.nunitoSansTextTheme(base);
    case 'outfit':
      return GoogleFonts.outfitTextTheme(base);
    case 'sora':
      return GoogleFonts.soraTextTheme(base);
    case 'poppins':
      return GoogleFonts.poppinsTextTheme(base);
    case 'nunito':
      return GoogleFonts.nunitoTextTheme(base);
    case 'jetbrains_mono':
      return GoogleFonts.jetBrainsMonoTextTheme(base);
    default:
      return base;
  }
}

ThemeMode resolveThemeMode(String mode) {
  switch (mode) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

ThemeData buildTheme({
  String neutralRamp = 'graphite',
  String? seed,
  required bool dark,
  bool amoled = false,
  String appFont = 'space_grotesk',
  ColorScheme? dynamicScheme,
}) {
  final effectiveRamp = kValidNeutralRamps.contains(neutralRamp)
      ? neutralRamp
      : (seed != null && kValidNeutralRamps.contains(seed) ? seed : 'graphite');

  final p = TechnicalPalette.resolve(
    ramp: effectiveRamp,
    dark: dark,
    amoled: amoled,
  );

  final cs = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: p.primaryFill,
    onPrimary: p.primaryOnFill,
    primaryContainer: p.raised,
    onPrimaryContainer: p.textPrimary,
    secondary: p.textSecondary,
    onSecondary: p.background,
    secondaryContainer: p.raised,
    onSecondaryContainer: p.textPrimary,
    tertiary: p.textSecondary,
    onTertiary: p.background,
    tertiaryContainer: p.raised,
    onTertiaryContainer: p.textPrimary,
    error: p.negative,
    onError: Colors.white,
    errorContainer: p.negative.withValues(alpha: 0.14),
    onErrorContainer: p.negative,
    surface: p.background,
    onSurface: p.textPrimary,
    onSurfaceVariant: p.textSecondary,
    surfaceContainerLowest: p.deepest,
    surfaceContainerLow: p.card,
    surfaceContainer: p.card,
    surfaceContainerHigh: p.raised,
    surfaceContainerHighest: p.raised,
    outline: p.hairlineStrong,
    outlineVariant: p.hairline,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: p.primaryFill,
    onInverseSurface: p.primaryOnFill,
    inversePrimary: p.primaryOnFill,
  );

  return _base(cs, p, appFont);
}

ThemeData _base(ColorScheme cs, TechnicalPalette p, String appFont) {
  final baseTextTheme = ThemeData(brightness: cs.brightness).textTheme;
  final fontTextTheme = _applyFont(appFont, baseTextTheme);

  const tabular = [FontFeature.tabularFigures()];
  final readableTextTheme = fontTextTheme.copyWith(
    displaySmall: fontTextTheme.displaySmall?.copyWith(
      fontWeight: FontWeight.w500,
      letterSpacing: -0.5,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    headlineLarge: fontTextTheme.headlineLarge?.copyWith(
      fontWeight: FontWeight.w500,
      letterSpacing: -0.4,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    headlineMedium: fontTextTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w500,
      letterSpacing: -0.3,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    headlineSmall: fontTextTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w500,
      letterSpacing: -0.2,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    titleLarge: fontTextTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w500,
      letterSpacing: -0.1,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    titleMedium: fontTextTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    titleSmall: fontTextTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w500,
      fontSize: 14,
      letterSpacing: 0,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    bodyLarge: fontTextTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w400,
      fontSize: 15,
      letterSpacing: 0,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    bodyMedium: fontTextTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w400,
      fontSize: 14,
      letterSpacing: 0,
      color: p.textSecondary,
      fontFeatures: tabular,
    ),
    bodySmall: fontTextTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w400,
      fontSize: 12,
      letterSpacing: 0,
      color: p.textMuted,
      fontFeatures: tabular,
    ),
    labelLarge: fontTextTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w500,
      fontSize: 14,
      letterSpacing: 0,
      color: p.textPrimary,
      fontFeatures: tabular,
    ),
    labelMedium: fontTextTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w500,
      fontSize: 12,
      letterSpacing: 0,
      color: p.textSecondary,
      fontFeatures: tabular,
    ),
    labelSmall: fontTextTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w400,
      fontSize: 11.5,
      letterSpacing: 0,
      color: p.textMuted,
      fontFeatures: tabular,
    ),
  );

  return ThemeData(
    colorScheme: cs,
    extensions: [p],
    scaffoldBackgroundColor: p.background,
    useMaterial3: true,
    splashFactory: NoSplash.splashFactory,
    highlightColor: p.hairline,
    textTheme: readableTextTheme,
    iconTheme: IconThemeData(color: p.textSecondary, size: 20),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: p.textPrimary,
      iconTheme: IconThemeData(color: p.textPrimary, size: 20),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: p.isLight ? Brightness.dark : Brightness.light,
        statusBarBrightness: p.isLight ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: p.isLight ? Brightness.dark : Brightness.light,
      ),
      titleTextStyle: readableTextTheme.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: p.textPrimary,
        letterSpacing: 0,
      ),
    ),
    cardTheme: CardThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.hairline, width: 1),
      ),
      elevation: 0,
      color: p.card,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.hairlineStrong, width: 1),
      ),
      titleTextStyle: readableTextTheme.titleLarge?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: p.textPrimary,
      ),
      contentTextStyle: readableTextTheme.bodyMedium?.copyWith(
        color: p.textSecondary,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: p.primaryFill,
      contentTextStyle: readableTextTheme.bodyMedium?.copyWith(
        color: p.primaryOnFill,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textColor: p.textPrimary,
      iconColor: p.textSecondary,
      dense: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.raised,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: readableTextTheme.bodyMedium?.copyWith(color: p.textMuted),
      labelStyle: readableTextTheme.bodyMedium?.copyWith(color: p.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.hairline, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.hairline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.hairlineStrong, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.negative, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.negative, width: 1.5),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.hairlineStrong, width: 1),
      ),
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      textStyle: readableTextTheme.bodyMedium?.copyWith(color: p.textPrimary),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.card),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        side: WidgetStatePropertyAll(BorderSide(color: p.hairlineStrong)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: p.hairline,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.primaryFill,
      linearTrackColor: p.barMuted,
      circularTrackColor: p.barMuted,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.primaryOnFill;
        }
        return p.textMuted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.primaryFill;
        }
        return p.raised;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return p.hairlineStrong;
      }),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.primaryFill;
        }
        return Colors.transparent;
      }),
      checkColor: WidgetStatePropertyAll(p.primaryOnFill),
      side: BorderSide(color: p.hairlineStrong, width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.primaryFill,
      inactiveTrackColor: p.barMuted,
      thumbColor: p.primaryFill,
      overlayColor: p.hairline,
      trackHeight: 3,
      valueIndicatorColor: p.primaryFill,
      valueIndicatorTextStyle: readableTextTheme.labelMedium?.copyWith(color: p.primaryOnFill),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: p.primaryFill,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: readableTextTheme.labelSmall?.copyWith(color: p.primaryOnFill),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.raised,
      selectedColor: p.primaryFill,
      disabledColor: p.raised,
      side: BorderSide(color: p.hairline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      labelStyle: readableTextTheme.labelMedium?.copyWith(color: p.textSecondary),
      secondaryLabelStyle: readableTextTheme.labelMedium?.copyWith(color: p.primaryOnFill),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.primaryFill;
          }
          return p.raised;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.primaryOnFill;
          }
          return p.textSecondary;
        }),
        side: WidgetStatePropertyAll(BorderSide(color: p.hairline, width: 1)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        textStyle: WidgetStatePropertyAll(
          readableTextTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.textPrimary,
      unselectedLabelColor: p.textMuted,
      dividerColor: p.hairline,
      indicatorColor: p.primaryFill,
      labelStyle: readableTextTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
      unselectedLabelStyle: readableTextTheme.labelLarge?.copyWith(fontWeight: FontWeight.w400),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.hairlineStrong),
      ),
      headerBackgroundColor: p.card,
      headerForegroundColor: p.textPrimary,
      dayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.primaryOnFill;
        }
        return p.textPrimary;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.primaryFill;
        }
        return Colors.transparent;
      }),
      todayForegroundColor: WidgetStatePropertyAll(p.textPrimary),
      todayBorder: BorderSide(color: p.hairlineStrong, width: 1.2),
      dividerColor: p.hairline,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: p.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.hairlineStrong),
      ),
      dialBackgroundColor: p.raised,
      dialHandColor: p.primaryFill,
      dialTextColor: p.textPrimary,
      hourMinuteColor: p.raised,
      hourMinuteTextColor: p.textPrimary,
      dayPeriodColor: p.raised,
      dayPeriodTextColor: p.textPrimary,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 0,
      backgroundColor: p.primaryFill,
      foregroundColor: p.primaryOnFill,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: p.primaryFill,
        foregroundColor: p.primaryOnFill,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: readableTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 14.5,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        backgroundColor: p.primaryFill,
        foregroundColor: p.primaryOnFill,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: readableTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 14.5,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: p.hairlineStrong, width: 1),
        textStyle: readableTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: readableTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

/// Fixed-width, highly legible font specifically tuned for emails, passwords,
/// serial numbers, IP/MAC addresses, and tabular hardware metadata.
TextStyle credentialFont({
  TextStyle? baseStyle,
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? letterSpacing,
}) {
  return GoogleFonts.jetBrainsMono(
    textStyle: baseStyle,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

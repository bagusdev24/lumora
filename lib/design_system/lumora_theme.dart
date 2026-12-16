import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class LumoraColors {
  static const deepGlacier = Color(0xFF0A1F44);
  static const oceanBlue = Color(0xFF0D3E7C);
  static const glacierPrimary = Color(0xFF1579E6);
  static const skyBlue = Color(0xFF5BAFF9);
  static const iceBlue = Color(0xFFB9DEFF);
  static const frostWhite = Color(0xFFEAF6FF);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const mediaCanvas = Color(0xFF15181D);
}

/// Neutral editor roles. User media is never tinted with brand colors.
abstract final class LumoraEditorColors {
  static const canvasDark = LumoraColors.mediaCanvas;
  static const canvasLight = Color(0xFFE6E8EB);
  static const chromeDark = Color(0xFF1C2026);
  static const cropScrim = Color(0x99000000);
  static const cropLine = Color(0xFFFFFFFF);
  static const cropGuide = Color(0x80FFFFFF);
  static const cropShadow = Color(0x66000000);

  static Color canvas(Brightness brightness) =>
      brightness == Brightness.dark ? canvasDark : canvasLight;
}

abstract final class LumoraSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const section = 40.0;
  static const touchTarget = 48.0;
}

abstract final class LumoraRadius {
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const extraLarge = 24.0;
  static const modal = 28.0;
  static const pill = 999.0;
}

abstract final class LumoraMotion {
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 400);

  static Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

abstract final class LumoraGradients {
  static const ocean = LinearGradient(
    colors: [LumoraColors.oceanBlue, LumoraColors.glacierPrimary],
  );
  static const sky = LinearGradient(
    colors: [LumoraColors.glacierPrimary, LumoraColors.skyBlue],
  );
  static const deep = LinearGradient(
    colors: [LumoraColors.deepGlacier, LumoraColors.oceanBlue],
  );
  static const frost = LinearGradient(
    colors: [LumoraColors.iceBlue, LumoraColors.frostWhite],
  );
}

abstract final class LumoraShadows {
  static const raised = [
    BoxShadow(color: Color(0x260A1F44), blurRadius: 20, offset: Offset(0, 8)),
  ];
}

abstract final class LumoraTypography {
  static const family = 'Plus Jakarta Sans';
  static const textTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w700,
      height: 1.13,
    ),
    displayMedium: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      height: 1.18,
    ),
    headlineLarge: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      height: 1.24,
    ),
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      height: 1.25,
    ),
    headlineSmall: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.35,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      height: 1.4,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.5,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.5,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.5,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.4,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.4,
    ),
  );
}

@immutable
class LumoraThemeTokens extends ThemeExtension<LumoraThemeTokens> {
  const LumoraThemeTokens({
    required this.secondaryText,
    required this.activeIcon,
    required this.selected,
    required this.focus,
    required this.navigationBackground,
    required this.action,
    required this.onAction,
  });

  final Color secondaryText;
  final Color activeIcon;
  final Color selected;
  final Color focus;
  final Color navigationBackground;
  final Color action;
  final Color onAction;

  Color get inactiveIcon => secondaryText;

  static LumoraThemeTokens of(BuildContext context) =>
      Theme.of(context).extension<LumoraThemeTokens>()!;

  @override
  LumoraThemeTokens copyWith({
    Color? secondaryText,
    Color? activeIcon,
    Color? selected,
    Color? focus,
    Color? navigationBackground,
    Color? action,
    Color? onAction,
  }) => LumoraThemeTokens(
    secondaryText: secondaryText ?? this.secondaryText,
    activeIcon: activeIcon ?? this.activeIcon,
    selected: selected ?? this.selected,
    focus: focus ?? this.focus,
    navigationBackground: navigationBackground ?? this.navigationBackground,
    action: action ?? this.action,
    onAction: onAction ?? this.onAction,
  );

  @override
  LumoraThemeTokens lerp(LumoraThemeTokens? other, double t) {
    if (other == null) return this;
    return LumoraThemeTokens(
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      activeIcon: Color.lerp(activeIcon, other.activeIcon, t)!,
      selected: Color.lerp(selected, other.selected, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      navigationBackground: Color.lerp(
        navigationBackground,
        other.navigationBackground,
        t,
      )!,
      action: Color.lerp(action, other.action, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
    );
  }
}

abstract final class LumoraTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static SystemUiOverlayStyle systemOverlay({
    required Brightness brightness,
    required Color background,
  }) {
    final dark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: brightness,
      systemNavigationBarColor: background,
      systemNavigationBarIconBrightness: dark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark
        ? LumoraColors.deepGlacier
        : LumoraColors.frostWhite;
    final foreground = dark
        ? LumoraColors.frostWhite
        : LumoraColors.deepGlacier;
    final surface = dark ? LumoraColors.oceanBlue : Colors.white;
    final container = dark ? LumoraColors.oceanBlue : LumoraColors.iceBlue;
    final tokens = LumoraThemeTokens(
      secondaryText: dark ? LumoraColors.iceBlue : LumoraColors.oceanBlue,
      activeIcon: dark ? LumoraColors.skyBlue : LumoraColors.oceanBlue,
      selected: dark ? LumoraColors.glacierPrimary : LumoraColors.iceBlue,
      focus: dark ? LumoraColors.skyBlue : LumoraColors.glacierPrimary,
      navigationBackground: background,
      action: dark ? LumoraColors.iceBlue : LumoraColors.oceanBlue,
      onAction: dark ? LumoraColors.deepGlacier : LumoraColors.frostWhite,
    );
    // The brand primary stays exact. Action colors handle small-text contrast.
    final scheme = ColorScheme(
      brightness: brightness,
      primary: LumoraColors.glacierPrimary,
      onPrimary: Colors.black,
      primaryContainer: container,
      onPrimaryContainer: foreground,
      secondary: tokens.activeIcon,
      onSecondary: tokens.onAction,
      secondaryContainer: container,
      onSecondaryContainer: foreground,
      tertiary: tokens.action,
      onTertiary: tokens.onAction,
      tertiaryContainer: container,
      onTertiaryContainer: foreground,
      surface: surface,
      onSurface: foreground,
      surfaceContainerLow: background,
      surfaceContainer: surface,
      surfaceContainerHigh: container,
      surfaceContainerHighest: container,
      onSurfaceVariant: tokens.secondaryText,
      surfaceTint: Colors.transparent,
      outline: tokens.activeIcon,
      outlineVariant: tokens.activeIcon.withValues(alpha: .28),
      error: LumoraColors.error,
      onError: Colors.black,
      errorContainer: dark ? LumoraColors.deepGlacier : Colors.white,
      onErrorContainer: dark
          ? LumoraColors.frostWhite
          : const Color(0xFF9D1C1C),
      inverseSurface: foreground,
      onInverseSurface: background,
      inversePrimary: tokens.activeIcon,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LumoraRadius.medium),
    );
    final inputShape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LumoraRadius.medium),
      borderSide: BorderSide(color: scheme.outline),
    );
    final label = LumoraTypography.textTheme.labelMedium!.copyWith(
      fontFamily: LumoraTypography.family,
    );
    final selectedIcon = IconThemeData(
      color: dark ? Colors.black : LumoraColors.oceanBlue,
    );
    final indicatorShape = StadiumBorder(
      side: BorderSide(color: dark ? tokens.selected : tokens.activeIcon),
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: LumoraTypography.family,
      textTheme: LumoraTypography.textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      focusColor: tokens.focus.withValues(alpha: .24),
      extensions: [tokens],
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.action,
          foregroundColor: tokens.onAction,
          minimumSize: const Size(0, LumoraSpacing.touchTarget),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          minimumSize: const Size(0, LumoraSpacing.touchTarget),
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: tokens.secondaryText),
        floatingLabelStyle: TextStyle(color: tokens.secondaryText),
        border: inputShape,
        enabledBorder: inputShape,
        focusedBorder: inputShape.copyWith(
          borderSide: BorderSide(color: tokens.focus, width: 2),
        ),
        errorStyle: TextStyle(color: scheme.onErrorContainer),
        errorBorder: inputShape.copyWith(
          borderSide: BorderSide(color: scheme.onErrorContainer),
        ),
        focusedErrorBorder: inputShape.copyWith(
          borderSide: BorderSide(color: scheme.onErrorContainer, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.navigationBackground,
        elevation: 0,
        indicatorColor: tokens.selected,
        indicatorShape: indicatorShape,
        labelTextStyle: WidgetStatePropertyAll(
          label.copyWith(color: foreground),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? selectedIcon
              : IconThemeData(color: tokens.inactiveIcon),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.navigationBackground,
        indicatorColor: tokens.selected,
        indicatorShape: indicatorShape,
        selectedIconTheme: selectedIcon,
        unselectedIconTheme: IconThemeData(color: tokens.inactiveIcon),
        selectedLabelTextStyle: label.copyWith(color: foreground),
        unselectedLabelTextStyle: label.copyWith(color: tokens.secondaryText),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LumoraRadius.modal),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LumoraRadius.modal),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: tokens.activeIcon,
        thumbColor: tokens.activeIcon,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.activeIcon,
      ),
    );
  }
}

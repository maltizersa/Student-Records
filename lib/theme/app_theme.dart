import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Red and white. Flat colors only (no gradients).
class AppColors {
  AppColors._();

  // Red: the brand color (header, buttons, avatars).
  static const primary = Color(0xFFB91C1C);
  static const primaryDark = Color(0xFF991B1B);

  /// Very light red, for badges and icon tiles on white.
  static const primarySoft = Color(0xFFFEF2F2);

  /// Light red outline for badges.
  static const primaryLine = Color(0xFFFECACA);

  // Neutrals: white cards on a very light gray page.
  static const background = Color(0xFFF6F6F7);
  static const surface = Colors.white;

  /// Soft gray fill of the form fields.
  static const field = Color(0xFFF2F3F5);
  static const textDark = Color(0xFF1F2328);
  static const textMuted = Color(0xFF6B7280);
  static const border = Color(0xFFE7E8EB);

  static const success = Color(0xFF16A34A);
  static const successSoft = Color(0xFFE6F6EC);

  // Destructive actions: a deeper red than the brand red.
  static const danger = Color(0xFF991B1B);
  static const dangerSoft = Color(0xFFFEF2F2);
}

class AppShadows {
  AppShadows._();

  /// Barely-there shadow that lifts white cards off the background.
  static final soft = [
    BoxShadow(
      color: AppColors.textDark.withValues(alpha: 0.05),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  /// Deeper shadow for things that sit on the edge of the red header.
  static final floating = [
    BoxShadow(
      color: AppColors.textDark.withValues(alpha: 0.10),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: AppColors.surface,
    error: AppColors.danger,
  );
  final radius = BorderRadius.circular(14);
  // Start from the default text theme so custom styles keep its font.
  final text = ThemeData(colorScheme: scheme).textTheme
      .apply(bodyColor: AppColors.textDark, displayColor: AppColors.textDark);
  final buttonText = text.labelLarge!.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  // Field icons and floating labels: gray, red when focused or invalid.
  Color fieldState(Set<WidgetState> states) {
    if (states.contains(WidgetState.error)) return AppColors.danger;
    if (states.contains(WidgetState.focused)) return AppColors.primary;
    return AppColors.textMuted;
  }

  // Soft gray fields with the label inside, and a red line when focused.
  UnderlineInputBorder line(Color color, double width) => UnderlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: color, width: width),
  );
  final noLine = UnderlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide.none,
  );

  return ThemeData(
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: AppColors.background,
    // Red app bar that flows into the red header band below it.
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: text.titleLarge!.copyWith(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.error)) return AppColors.dangerSoft;
        return AppColors.field;
      }),
      hoverColor: Colors.transparent,
      contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      errorMaxLines: 2,
      prefixIconColor: WidgetStateColor.resolveWith(fieldState),
      labelStyle: const TextStyle(color: AppColors.textMuted),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) =>
            TextStyle(color: fieldState(states), fontWeight: FontWeight.w600),
      ),
      border: noLine,
      enabledBorder: noLine,
      disabledBorder: noLine,
      focusedBorder: line(AppColors.primary, 2),
      errorBorder: noLine,
      focusedErrorBorder: line(AppColors.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textDark,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: const BorderSide(color: AppColors.border, width: 1.2),
        textStyle: buttonText,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 3,
      highlightElevation: 5,
      shape: const StadiumBorder(),
      extendedTextStyle: buttonText,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: text.titleLarge!.copyWith(
        color: AppColors.textDark,
        fontWeight: FontWeight.w700,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border),
  );
}

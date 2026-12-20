import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_text_styles.dart';

// ═══════════════════════════════════════════════════════════════
// ✅ AppThemeExtension — ألوان semantic إضافية لكل وضع
// ═══════════════════════════════════════════════════════════════
@immutable
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final Color success;
  final Color warning;
  final Color info;
  final Color store;
  final Color repair;
  final Color flexy;
  final Color orders;
  final Color dashboard;
  final Color settings;
  final Color pending;
  final Color confirmed;
  final Color processing;
  final Color delivered;
  final Color cancelled;

  const AppThemeExtension({
    required this.success,
    required this.warning,
    required this.info,
    required this.store,
    required this.repair,
    required this.flexy,
    required this.orders,
    required this.dashboard,
    required this.settings,
    required this.pending,
    required this.confirmed,
    required this.processing,
    required this.delivered,
    required this.cancelled,
  });

  @override
  AppThemeExtension copyWith({
    Color? success,
    Color? warning,
    Color? info,
    Color? store,
    Color? repair,
    Color? flexy,
    Color? orders,
    Color? dashboard,
    Color? settings,
    Color? pending,
    Color? confirmed,
    Color? processing,
    Color? delivered,
    Color? cancelled,
  }) {
    return AppThemeExtension(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      store: store ?? this.store,
      repair: repair ?? this.repair,
      flexy: flexy ?? this.flexy,
      orders: orders ?? this.orders,
      dashboard: dashboard ?? this.dashboard,
      settings: settings ?? this.settings,
      pending: pending ?? this.pending,
      confirmed: confirmed ?? this.confirmed,
      processing: processing ?? this.processing,
      delivered: delivered ?? this.delivered,
      cancelled: cancelled ?? this.cancelled,
    );
  }

  @override
  AppThemeExtension lerp(ThemeExtension<AppThemeExtension>? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      store: Color.lerp(store, other.store, t)!,
      repair: Color.lerp(repair, other.repair, t)!,
      flexy: Color.lerp(flexy, other.flexy, t)!,
      orders: Color.lerp(orders, other.orders, t)!,
      dashboard: Color.lerp(dashboard, other.dashboard, t)!,
      settings: Color.lerp(settings, other.settings, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      confirmed: Color.lerp(confirmed, other.confirmed, t)!,
      processing: Color.lerp(processing, other.processing, t)!,
      delivered: Color.lerp(delivered, other.delivered, t)!,
      cancelled: Color.lerp(cancelled, other.cancelled, t)!,
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// AppTheme
// ═══════════════════════════════════════════════════════════════
class AppTheme {
  AppTheme._();

  // ─────────── Light ───────────
  static ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.textOnPrimary,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surfaceAlt,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      error: AppColors.error,
      onError: Colors.white,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.textPrimary),
      bodyMedium: TextStyle(color: AppColors.textPrimary),
      bodySmall: TextStyle(color: AppColors.textSecondary),
      titleLarge: TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w700,
      ),
      labelLarge: TextStyle(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
      iconTheme: IconThemeData(color: AppColors.textPrimary),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: AppTextStyles.caption,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.error, width: 1.6),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        textStyle: AppTextStyles.button,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    extensions: const [
      AppThemeExtension(
        success: AppColors.success,
        warning: AppColors.warning,
        info: AppColors.info,
        store: AppColors.store,
        repair: AppColors.repair,
        flexy: AppColors.flexy,
        orders: AppColors.orders,
        dashboard: AppColors.dashboard,
        settings: AppColors.settings,
        pending: AppColors.pending,
        confirmed: AppColors.confirmed,
        processing: AppColors.processing,
        delivered: AppColors.delivered,
        cancelled: AppColors.cancelled,
      ),
    ],
  );

  // ─────────── Dark ───────────
  static ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0D1117),
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF64B5F6),
      onPrimary: Color(0xFF06213A),
      secondary: Color(0xFF4DD0E1),
      onSecondary: Color(0xFF06213A),
      surface: Color(0xFF151A21),
      onSurface: Color(0xFFE8EDF3),
      surfaceContainer: Color(0xFF1B222C),
      surfaceContainerHighest: Color(0xFF232B36),
      onSurfaceVariant: Color(0xFFB7C0CB),
      outline: Color(0xFF394452),
      outlineVariant: Color(0xFF2D3540),
      error: AppColors.error,
      onError: Colors.white,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Color(0xFFE8EDF3)),
      bodyMedium: TextStyle(color: Color(0xFFE8EDF3)),
      bodySmall: TextStyle(color: Color(0xFFB7C0CB)),
      titleLarge: TextStyle(
        color: Color(0xFFE8EDF3),
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: Color(0xFFE8EDF3),
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        color: Color(0xFFB7C0CB),
        fontWeight: FontWeight.w700,
      ),
      labelLarge: TextStyle(
        color: Color(0xFFE8EDF3),
        fontWeight: FontWeight.w700,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF151A21),
      foregroundColor: Color(0xFFE8EDF3),
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: Color(0xFFE8EDF3),
      ),
      iconTheme: IconThemeData(color: Color(0xFFE8EDF3)),
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF151A21),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1B222C),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(color: Color(0xFF8E99A7)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: Color(0xFF394452)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: Color(0xFF394452)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: Color(0xFF64B5F6), width: 1.6),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF151A21),
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF151A21),
      surfaceTintColor: Colors.transparent,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF64B5F6),
        foregroundColor: const Color(0xFF06213A),
        minimumSize: const Size.fromHeight(52),
        textStyle: AppTextStyles.button,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF232B36),
      contentTextStyle: const TextStyle(color: Color(0xFFE8EDF3)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFF2D3540),
      thickness: 1,
      space: 1,
    ),
    extensions: const [
      AppThemeExtension(
        success: Color(0xFF81C784),
        warning: Color(0xFFFFB74D),
        info: Color(0xFF64B5F6),
        store: Color(0xFFFF8A8A),
        repair: Color(0xFF72DED4),
        flexy: Color(0xFF6CD3EC),
        orders: Color(0xFFB5DFC3),
        dashboard: Color(0xFFFFCC80),
        settings: Color(0xFFB0BEC5),
        pending: Color(0xFFFFB74D),
        confirmed: Color(0xFF64B5F6),
        processing: Color(0xFFBA68C8),
        delivered: Color(0xFF81C784),
        cancelled: Color(0xFFEF9A9A),
      ),
    ],
  );
}

import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppGradients {
  AppGradients._();

  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primaryDark],
  );

  static const LinearGradient splash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
  );

  static LinearGradient service(Color c) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [c, Color.lerp(c, Colors.black, 0.25)!],
  );

  /// ✅ Hero gradient يتكيف مع Dark Mode
  static LinearGradient hero({bool isDark = false}) => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: isDark
        ? const [Color(0xFF1A2332), Color(0xFF0F1620)]
        : const [Color(0xFF0D47A1), Color(0xFF1E88E5)],
  );

  /// ✅ Gradient لأي accent color
  static LinearGradient accent(Color color, {bool isDark = false}) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [color, Color.lerp(color, Colors.black, .35)!]
          : [color, Color.lerp(color, Colors.black, .18)!],
    );
  }
}

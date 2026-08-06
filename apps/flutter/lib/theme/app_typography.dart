import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static TextTheme theme(TextTheme base) => base.copyWith(
        displaySmall: base.displaySmall?.copyWith(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
          color: AppColors.text,
        ),
        headlineSmall: base.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        titleLarge: base.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        titleMedium: base.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
        bodyLarge: base.bodyLarge?.copyWith(
          fontSize: 16,
          height: 1.45,
          color: AppColors.text,
        ),
        bodyMedium: base.bodyMedium?.copyWith(
          fontSize: 14,
          height: 1.4,
          color: AppColors.textMuted,
        ),
        bodySmall: base.bodySmall?.copyWith(
          fontSize: 12,
          height: 1.35,
          color: AppColors.textMuted,
        ),
      );
}

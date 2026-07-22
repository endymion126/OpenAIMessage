import 'package:flutter/material.dart';

/// AIMessage 设计系统 - 温暖色调
/// 
/// 核心色板：
/// - 奶油纸 #FDF8F3 (背景)
/// - 暖墨 #2D2016 (文字)
/// - 朱红 #D4483A (印章/AI标识)
/// - 琥珀 #D4944A (AI元素)
/// - 金 #E8A050 (记忆)
/// - 珊瑚 #E88B6B (强调)

class AppColors {
  AppColors._();

  // 核心色板
  static const Color paper = Color(0xFFFDF8F3);
  static const Color ink = Color(0xFF2D2016);
  static const Color inkLight = Color(0xFFC9B8A8);
  static const Color inkMuted = Color(0xFF8B7A6A);
  
  // 功能色
  static const Color cinnabar = Color(0xFFD4483A);    // 朱红 - 印章/AI标识
  static const Color amber = Color(0xFFD4944A);       // 琥珀 - AI元素
  static const Color gold = Color(0xFFE8A050);        // 金 - 记忆
  static const Color coral = Color(0xFFE88B6B);       // 珊瑚 - 强调
  static const Color terracotta = Color(0xFFC97B5D);  // 赭石
  
  // 语义色
  static const Color success = Color(0xFF5A8F5A);
  static const Color warning = Color(0xFFE8A050);
  static const Color error = Color(0xFFD4483A);
  
  // 背景色
  static const Color background = paper;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFAF6F0);
  
  // 渐变
  static const LinearGradient warmGradient = LinearGradient(
    colors: [coral, amber],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient aiGradient = LinearGradient(
    colors: [amber, gold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTextStyles {
  AppTextStyles._();
  
  // 标题
  static const TextStyle h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  
  static const TextStyle h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  
  static const TextStyle h3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  
  // 正文
  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );
  
  static const TextStyle bodySmall = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.inkLight,
  );
  
  // 标签
  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.inkMuted,
  );
}

class AppSpacing {
  AppSpacing._();
  
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
}

class AppTheme {
  AppTheme._();
  
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.light(
      primary: AppColors.amber,
      secondary: AppColors.coral,
      surface: AppColors.surface,
      error: AppColors.error,
      onPrimary: AppColors.paper,
      onSecondary: AppColors.paper,
      onSurface: AppColors.ink,
    ),
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
    ),
    cardTheme: CardTheme(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.amber,
        foregroundColor: AppColors.paper,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.cinnabar,
      foregroundColor: AppColors.paper,
    ),
  );
}
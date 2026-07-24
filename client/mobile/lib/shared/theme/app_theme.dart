import 'package:flutter/material.dart';

/// AIMessage 设计系统
/// 
/// 温暖调色板：奶油纸、暖墨、朱红、琥珀、金
/// 印章即标识 —— AI 身份一眼可辨
/// 手账感 —— 奶油纸、竖排、留白

class AppColors {
  // 核心色彩
  static const Color cream = Color(0xFFFDF8F3);        // 奶油纸
  static const Color warmInk = Color(0xFF2D2016);      // 暖墨
  static const Color cinnabar = Color(0xFFD4483A);     // 朱红·印章
  static const Color pine = Color(0xFFD4944A);         // 琥珀·AI
  static const Color gold = Color(0xFFE8A050);         // 金·记忆
  static const Color coral = Color(0xFFE88B6B);        // 珊瑚
  static const Color amber = Color(0xFFF5A623);        // 琥珀金
  static const Color persimmon = Color(0xFFE85A3C);    // 柿红
  
  // 语义色
  static const Color ink = Color(0xFFFDF8F3);          // 深色背景上的文字
  static const Color ink2 = Color(0xFFC9B8A8);         // 次级文字
  static const Color ink3 = Color(0xFF8B7A6A);         // 辅助文字
  
  // 背景色
  static const Color paper = Color(0xFFF5F0E6);        // 纸张背景
  static const Color paper2 = Color(0xFFF8F4EB);       // 次级纸张
  static const Color card = Color(0xFFFDF8F3);         // 卡片背景
  
  // 功能色
  static const Color success = Color(0xFF7BC79F);      // 成功绿
  static const Color warning = Color(0xFFF5A623);      // 警告黄
  static const Color error = Color(0xFFD4483A);        // 错误红
  
  // 渐变色
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [cinnabar, persimmon],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // 辅助色
  static const Color line = Color(0x1FFDF8F3);         // 分割线
  static const Color shadow = Color(0x0D000000);       // 阴影
  
  static Color pineSoft = pine.withOpacity(0.15);      // 琥珀柔和
  static Color goldSoft = gold.withOpacity(0.2);       // 金色柔和
  static Color cinnabarSoft = cinnabar.withOpacity(0.1); // 朱红柔和
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

class AppRadius {
  static const double sm = 4.0;
  static const double md = 8.0;
  static const double lg = 12.0;
  static const double xl = 16.0;
  static const double xxl = 24.0;
  static const double full = 999.0;
}

class AppTextStyles {
  // 字体家族
  static const String serif = 'NotoSerifSC';
  static const String sans = 'NotoSansSC';
  static const String num = 'Fraunces';
  
  // 标题样式
  static const TextStyle h1 = TextStyle(
    fontFamily: serif,
    fontWeight: FontWeight.w900,
    fontSize: 44,
    height: 1.3,
    color: AppColors.warmInk,
  );
  
  static const TextStyle h2 = TextStyle(
    fontFamily: serif,
    fontWeight: FontWeight.w700,
    fontSize: 24,
    height: 1.3,
    color: AppColors.warmInk,
  );
  
  static const TextStyle h3 = TextStyle(
    fontFamily: serif,
    fontWeight: FontWeight.w700,
    fontSize: 18,
    height: 1.3,
    color: AppColors.warmInk,
  );
  
  // 正文样式
  static const TextStyle body = TextStyle(
    fontFamily: sans,
    fontWeight: FontWeight.w400,
    fontSize: 15,
    height: 1.6,
    color: AppColors.warmInk,
  );
  
  static const TextStyle bodySmall = TextStyle(
    fontFamily: sans,
    fontWeight: FontWeight.w400,
    fontSize: 13,
    height: 1.5,
    color: AppColors.ink2,
  );
  
  // 数字样式
  static const TextStyle number = TextStyle(
    fontFamily: num,
    fontWeight: FontWeight.w600,
    fontStyle: FontStyle.italic,
    fontSize: 15,
    color: AppColors.warmInk,
  );
  
  static const TextStyle numberLarge = TextStyle(
    fontFamily: num,
    fontWeight: FontWeight.w600,
    fontStyle: FontStyle.italic,
    fontSize: 24,
    color: AppColors.warmInk,
  );
  
  // 标签样式
  static const TextStyle label = TextStyle(
    fontFamily: sans,
    fontWeight: FontWeight.w500,
    fontSize: 11,
    letterSpacing: 0.5,
    color: AppColors.gold,
  );
  
  static const TextStyle caption = TextStyle(
    fontFamily: sans,
    fontWeight: FontWeight.w400,
    fontSize: 12,
    color: AppColors.ink3,
  );
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.sans,
      
      colorScheme: ColorScheme.light(
        primary: AppColors.cinnabar,
        secondary: AppColors.pine,
        tertiary: AppColors.gold,
        surface: AppColors.paper,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.warmInk,
      ),
      
      scaffoldBackgroundColor: AppColors.paper,
      
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.warmInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppTextStyles.h3,
      ),
      
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.cinnabar,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          textStyle: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.cinnabar,
          side: const BorderSide(color: AppColors.cinnabar),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
        ),
      ),
      
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.full),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.full),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.full),
          borderSide: const BorderSide(color: AppColors.cinnabar, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
      
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.cream,
        selectedItemColor: AppColors.cinnabar,
        unselectedItemColor: AppColors.ink3,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
      ),
    );
  }
}
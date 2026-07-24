import 'package:flutter/material.dart';

/// AI 印章组件
/// 
/// 用于标识 AI 分身身份的印章组件
/// 根据 PRD：AI 生成的每条消息都带印章标识
class AISeal extends StatelessWidget {
  final double size;
  final Color? color;
  final bool small;
  final String? text;
  
  const AISeal({
    super.key,
    this.size = 28,
    this.color,
    this.small = false,
    this.text,
  });
  
  /// 琥珀印章（AI 分身）
  AISeal.pine({
    super.key,
    this.size = 28,
    this.small = false,
    this.text,
  }) : color = AppColors.pine;
  
  /// 金色印章（记忆相关）
  AISeal.gold({
    super.key,
    this.size = 28,
    this.small = false,
    this.text,
  }) : color = AppColors.gold;
  
  /// 朱红印章（品牌标识）
  AISeal.cinnabar({
    super.key,
    this.size = 28,
    this.small = false,
    this.text,
  }) : color = AppColors.cinnabar;
  
  @override
  Widget build(BuildContext context) {
    final sealColor = color ?? AppColors.pine;
    final actualSize = small ? size * 0.6 : size;
    final fontSize = actualSize * 0.35;
    
    return Container(
      width: actualSize,
      height: actualSize,
      decoration: BoxDecoration(
        color: sealColor,
        borderRadius: BorderRadius.circular(actualSize * 0.2),
        boxShadow: [
          BoxShadow(
            color: sealColor.withOpacity(0.3),
            blurRadius: actualSize * 0.2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          text ?? '分',
          style: TextStyle(
            color: const Color(0xFFFFF6EC),
            fontSize: fontSize,
            fontFamily: 'NotoSerifSC',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// 品牌大印章
class BrandSeal extends StatelessWidget {
  final double size;
  
  const BrandSeal({super.key, this.size = 64});
  
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.cinnabar,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: AppColors.cinnabar.withOpacity(0.4),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.1),
          ),
          BoxShadow(
            color: Color(0xB3FFF6EC),
            blurRadius: 0,
            spreadRadius: size * 0.05,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '友',
            style: TextStyle(
              color: Color(0xFFFFF6EC),
              fontSize: size * 0.32,
              fontFamily: 'NotoSerifSC',
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          Text(
            '伴',
            style: TextStyle(
              color: Color(0xFFFFF6EC),
              fontSize: size * 0.32,
              fontFamily: 'NotoSerifSC',
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// 托管状态标签
class HostedTag extends StatelessWidget {
  final String text;
  final bool isActive;
  
  const HostedTag({
    super.key,
    this.text = '托管中',
    this.isActive = true,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? AppColors.pineSoft : AppColors.line,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isActive)
            AISeal.pine(size: 13, small: true),
          if (isActive) const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? AppColors.pine : AppColors.ink3,
              fontFamily: 'NotoSansSC',
            ),
          ),
        ],
      ),
    );
  }
}

/// 未读消息徽章
class UnreadBadge extends StatelessWidget {
  final int count;
  
  const UnreadBadge({super.key, required this.count});
  
  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    
    return Container(
      constraints: const BoxConstraints(
        minWidth: 18,
        minHeight: 18,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: AppColors.cinnabar,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Center(
        child: Text(
          count > 99 ? '99+' : count.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontFamily: 'Fraunces',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// 话题灵感卡片
class TopicCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  
  const TopicCard({
    super.key,
    required this.title,
    this.subtitle,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: Color(0xFFEFD9B8)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.warmInk,
              ),
            ),
            if (subtitle != null) ...[
              SizedBox(height: 2),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.ink3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 圆形头像
class Avatar extends StatelessWidget {
  final String text;
  final Color? backgroundColor;
  final double size;
  final bool isHosted;
  
  const Avatar({
    super.key,
    required this.text,
    this.backgroundColor,
    this.size = 50,
    this.isHosted = false,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.cinnabar,
        borderRadius: isHosted
            ? BorderRadius.circular(size * 0.25)
            : BorderRadius.circular(size * 0.5),
        border: isHosted
            ? Border.all(
                color: AppColors.pine,
                width: 2,
              )
            : null,
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.36,
            fontFamily: 'NotoSerifSC',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// 色彩常量引用（简化导入）
class AppColors {
  static const Color cream = Color(0xFFFDF8F3);
  static const Color warmInk = Color(0xFF2D2016);
  static const Color cinnabar = Color(0xFFD4483A);
  static const Color pine = Color(0xFFD4944A);
  static const Color gold = Color(0xFFE8A050);
  static const Color coral = Color(0xFFE88B6B);
  static const Color amber = Color(0xFFF5A623);        // 琥珀金
  static const Color persimmon = Color(0xFFE85A3C);   // 柿红
  static const Color ink = Color(0xFFFDF8F3);
  static const Color ink2 = Color(0xFFC9B8A8);
  static const Color ink3 = Color(0xFF8B7A6A);
  static const Color paper = Color(0xFFF5F0E6);
  static const Color paper2 = Color(0xFFF8F4EB);
  static const Color card = Color(0xFFFDF8F3);
  static const Color line = Color(0x1FFDF8F3);
  static const Color success = Color(0xFF7BC79F);
  static const Color error = Color(0xFFD4483A);
  
  static Color get pineSoft => pine.withOpacity(0.15);
  static Color get goldSoft => gold.withOpacity(0.2);
  static Color get cinnabarSoft => cinnabar.withOpacity(0.1);
}
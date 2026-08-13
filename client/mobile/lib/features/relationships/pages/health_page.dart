import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../core/models/relationship.dart';
import '../../../core/state/relationship_state.dart';
import '../../../core/services/relationship_ai_service.dart';
import '../../../core/services/llm_service.dart';

/// 关系健康页面
/// 
/// 设计稿：18-health.html
class HealthPage extends ConsumerStatefulWidget {
  const HealthPage({super.key});

  @override
  ConsumerState<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends ConsumerState<HealthPage> {
  late final RelationshipAIService _aiService;
  bool _aiServiceInitialized = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(relationshipProvider.notifier).load();
    });
  }

  void _initAIService() {
    if (_aiServiceInitialized) return;
    try {
      final llmService = ref.read(llmServiceProvider);
      _aiService = RelationshipAIService(llmService);
      _aiServiceInitialized = true;
    } catch (e) {
      debugPrint('⚠️ [HealthPage] 初始化 AI 服务失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(relationshipProvider);
    _initAIService();

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildNavbar(),
            Expanded(
              child: state.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.cinnabar),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.read(relationshipProvider.notifier).refresh(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeroCard(state),
                            if (state.needsAttention.isNotEmpty) ...[
                              _buildSectionTitle('建议本周维护 · ${state.needsAttention.length} 人'),
                              ...state.needsAttention.take(3).map((r) => _buildRelationshipCard(r)),
                            ],
                            if (_aiServiceInitialized && state.needsAttention.isNotEmpty)
                              _buildAISuggestionCard(state.needsAttention.first),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              child: Center(
                                child: Text(
                                  '分数仅自己可见 · 不做好友排名 · 趋势比绝对分更重要',
                                  style: TextStyle(fontSize: 10.5, color: AppColors.ink3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          const Text(
            '关系资产',
            style: TextStyle(
              fontFamily: 'NotoSerifSC',
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => context.go('/relationships/calendar'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '社交日历',
                    style: TextStyle(fontSize: 12, color: Color(0xFF7A5E22)),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios, size: 10, color: Color(0xFF7A5E22)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(RelationshipState state) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2016),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'RELATIONSHIP PORTFOLIO · 仅自己可见',
            style: TextStyle(fontSize: 11.5, color: Color(0xFFB9AC9A), letterSpacing: 1.5),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${state.totalScore}',
                style: const TextStyle(
                  fontFamily: 'Fraunces',
                  fontSize: 46,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFF5EFE4),
                ),
              ),
              const SizedBox(width: 14),
              if (state.trend.isNotEmpty)
                Text(
                  state.trend,
                  style: TextStyle(
                    fontSize: 12,
                    color: state.trend.contains('▲') ? const Color(0xFF7BC79F) : 
                           state.trend.contains('▼') ? const Color(0xFFD97B6C) : 
                           const Color(0xFFB9AC9A),
                  ),
                ),
              const Spacer(),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Center(
                  child: Text(
                    '检',
                    style: TextStyle(
                      fontFamily: 'NotoSerifSC',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2D2016),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _buildSummaryText(state),
            style: const TextStyle(fontSize: 12, color: Color(0xFFB9AC9A), height: 1.6),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _buildDistributionItem(state.intimateCount, '🟢 亲密', const Color(0xFF7BC79F)),
              const SizedBox(width: 7),
              _buildDistributionItem(state.fadingCount, '🟡 变淡', const Color(0xFFE8C87E)),
              const SizedBox(width: 7),
              _buildDistributionItem(state.attentionCount, '🟠 待关注', const Color(0xFFE09A5B)),
              const SizedBox(width: 7),
              _buildDistributionItem(state.warningCount, '🔴 预警', const Color(0xFFD97B6C)),
            ],
          ),
        ],
      ),
    );
  }

  String _buildSummaryText(RelationshipState state) {
    final total = state.relationships.length;
    if (total == 0) return '暂无关系数据，开始聊天吧';
    
    final warning = state.warningCount;
    final attention = state.attentionCount;
    final fading = state.fadingCount;
    
    if (warning == 0 && attention == 0 && fading == 0) {
      return '你的关系网络整体健康，继续保持！';
    }
    
    final parts = <String>[];
    if (fading > 0) parts.add('$fading 段关系正在悄悄变淡');
    if (attention > 0) parts.add('$attention 段需要你的关注');
    if (warning > 0) parts.add('$warning 段需要紧急维护');
    
    return '你的关系网络整体健康。${parts.join('，')}。';
  }

  Widget _buildDistributionItem(int count, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF5EFE4).withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Color(0xFFB9AC9A)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'NotoSerifSC',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () {},
            child: const Text(
              '体检周报',
              style: TextStyle(fontSize: 11.5, color: AppColors.cinnabar),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRelationshipCard(Relationship rel) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildAvatar(rel),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      rel.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 7),
                    _buildStatusChip(rel.status),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  rel.reason,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.ink2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          _buildGauge(rel),
          const SizedBox(width: 13),
          _buildActionButton(rel),
        ],
      ),
    );
  }

  Widget _buildAvatar(Relationship rel) {
    final colorStr = rel.avatarColor ?? '0xFF7A4C5B';
    final color = Color(int.parse(colorStr.startsWith('0x') ? colorStr : '0xFF$colorStr'));
    
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Center(
        child: Text(
          rel.avatarText,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(RelationshipStatus status) {
    Color bgColor;
    Color textColor;
    
    switch (status) {
      case RelationshipStatus.warning:
        bgColor = AppColors.cinnabar.withValues(alpha: 0.15);
        textColor = AppColors.cinnabar;
        break;
      case RelationshipStatus.attention:
        bgColor = AppColors.gold.withValues(alpha: 0.2);
        textColor = const Color(0xFF7A5E22);
        break;
      case RelationshipStatus.fading:
        bgColor = AppColors.ink2.withValues(alpha: 0.15);
        textColor = AppColors.ink2;
        break;
      case RelationshipStatus.intimate:
        bgColor = AppColors.success.withValues(alpha: 0.15);
        textColor = AppColors.success;
        break;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '${status.emoji} ${status.label}',
        style: TextStyle(fontSize: 10, color: textColor),
      ),
    );
  }

  Widget _buildGauge(Relationship rel) {
    final color = rel.status == RelationshipStatus.warning
        ? AppColors.cinnabar
        : rel.status == RelationshipStatus.attention
            ? const Color(0xFFC98A3B)
            : AppColors.ink2;
    
    final trendText = rel.status == RelationshipStatus.warning
        ? '下滑中'
        : rel.status == RelationshipStatus.attention
            ? '持平'
            : '缓降';
    
    return SizedBox(
      width: 52,
      child: Column(
        children: [
          Text(
            '${rel.score}',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.ink2.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: rel.score / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            trendText,
            style: TextStyle(fontSize: 9.5, color: color, letterSpacing: 1),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(Relationship rel) {
    Color bgColor;
    Color textColor;
    
    switch (rel.status) {
      case RelationshipStatus.warning:
        bgColor = AppColors.cinnabar;
        textColor = Colors.white;
        break;
      case RelationshipStatus.attention:
        bgColor = AppColors.gold.withValues(alpha: 0.2);
        textColor = const Color(0xFF7A5E22);
        break;
      default:
        bgColor = AppColors.ink.withValues(alpha: 0.1);
        textColor = AppColors.ink2;
    }
    
    return GestureDetector(
      onTap: () => context.go('/chat/${rel.conversationId}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          rel.suggestion,
          style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Widget _buildAISuggestionCard(Relationship rel) {
    return FutureBuilder<String>(
      future: _aiService.getCachedSuggestionTitle(rel),
      builder: (context, titleSnapshot) {
        return FutureBuilder<String>(
          future: _aiService.getCachedSuggestionContent(rel),
          builder: (context, contentSnapshot) {
            final title = titleSnapshot.data ?? '给${rel.name}补一份「迟到的认真」';
            final content = contentSnapshot.data ?? '分身建议主动问候TA最近的近况，保持关系温度。';
            
            return Container(
              margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                border: Border.all(color: const Color(0xFFE7D5AE)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Center(
                      child: Text(
                        '议',
                        style: TextStyle(
                          fontFamily: 'NotoSerifSC',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2D2016),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'NotoSerifSC',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7A5E22),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          content,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF9A7E3E),
                            height: 1.65,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => context.go('/chat/${rel.conversationId}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.cinnabar,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '起草',
                        style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

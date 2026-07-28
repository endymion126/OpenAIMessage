import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/hosting_engine.dart';
import '../../../core/services/pending_confirmation.dart';
import '../../../core/state/conversation_state.dart';

/// AI 托管会话摘要横幅
/// 当会话处于托管模式且有摘要时显示
class HostingSummaryBanner extends ConsumerWidget {
  final String conversationId;

  const HostingSummaryBanner({
    super.key,
    required this.conversationId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 检查是否有待确认消息
    final pendingState = ref.watch(pendingConfirmationProvider);
    final pendingCount = pendingState.countForConversation(conversationId);
    
    // 如果有待确认消息，不显示摘要横幅
    if (pendingCount > 0) {
      debugPrint('[HostingSummaryBanner] 有待确认消息($pendingCount条)，不显示摘要');
      return const SizedBox.shrink();
    }
    
    // 检查会话是否处于托管模式
    final convState = ref.watch(conversationListProvider);
    final conv = convState.conversations
        .where((c) => c.id == conversationId)
        .firstOrNull;

    if (conv == null) {
      debugPrint('[HostingSummaryBanner] 会话不存在，不显示摘要');
      return const SizedBox.shrink();
    }

    debugPrint('[HostingSummaryBanner] 会话状态: mode=${conv.mode}, hostingAgentId=${conv.hostingAgentId}, isHosted=${conv.isHosted}');

    if (!conv.isHosted) {
      debugPrint('[HostingSummaryBanner] 会话不是托管模式，不显示摘要');
      return const SizedBox.shrink();
    }

    // 获取摘要
    final engine = ref.watch(hostingEngineProvider);
    final summary = engine.getSummary(conversationId);
    
    debugPrint('[HostingSummaryBanner] 获取到摘要: ${summary != null ? "${summary.length} 字符" : "null"}');

    if (summary == null || summary.isEmpty) {
      debugPrint('[HostingSummaryBanner] 摘要为空，不显示');
      return const SizedBox.shrink();
    }
    
    debugPrint('[HostingSummaryBanner] 显示摘要横幅');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF4A90E2).withValues(alpha: 0.1),
            const Color(0xFF7B68EE).withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF4A90E2).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF4A90E2).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 12,
                      color: Color(0xFF4A90E2),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'AI 摘要',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4A90E2),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Icon(
                Icons.chat_bubble_outline,
                size: 14,
                color: const Color(0xFF666666),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF333333),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

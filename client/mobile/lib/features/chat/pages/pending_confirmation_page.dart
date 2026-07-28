import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/hosting_engine.dart';
import '../../../core/services/pending_confirmation.dart';

/// 待确认消息页面（按照设计稿 16-review-queue.html 实现）
class PendingConfirmationPage extends ConsumerWidget {
  final String conversationId;

  const PendingConfirmationPage({
    super.key,
    required this.conversationId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingState = ref.watch(pendingConfirmationProvider);
    final items = pendingState.items
        .where((item) => item.conversationId == conversationId)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFDF8F3),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C3E2D)),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          '互动审核',
          style: TextStyle(
            color: Color(0xFF2C3E2D),
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF3E6B6B).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'L2 确认模式',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF3E6B6B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                '暂无待确认消息',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF8A8A8A),
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    itemCount: items.length + 1, // +1 for header
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _buildHeader(context, ref, items.length);
                      }
                      final item = items[index - 1];
                      return _PendingConfirmationCard(
                        item: item,
                        onApprove: () => _handleApprove(context, ref, item.id),
                        onReject: () => _handleReject(context, ref, item.id),
                        onEdit: () => _handleEdit(context, ref, item),
                      );
                    },
                  ),
                ),
                if (items.isNotEmpty) _buildFooter(context, ref, items.length),
              ],
            ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          const Text(
            '分身想替你回复',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2C3E2D),
              fontFamily: 'serif',
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$count 条待确认',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF8A8A8A),
            ),
          ),
          const Spacer(),
          if (count > 1)
            GestureDetector(
              onTap: () => _handleApproveAll(context, ref),
              child: const Text(
                '全部通过',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFFC84B2C),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, WidgetRef ref, int count) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: () => _handleApproveAll(context, ref),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3E6B6B),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: Text(
            '通过全部 $count 条 · 分身将带标识发出',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  void _handleApprove(BuildContext context, WidgetRef ref, String confirmationId) {
    final engine = ref.read(hostingEngineProvider);
    engine.approveConfirmation(confirmationId);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('消息已发送'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleApproveAll(BuildContext context, WidgetRef ref) {
    final pendingState = ref.read(pendingConfirmationProvider);
    final items = pendingState.items
        .where((item) => item.conversationId == conversationId)
        .toList();
    
    final engine = ref.read(hostingEngineProvider);
    for (final item in items) {
      engine.approveConfirmation(item.id);
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已通过 ${items.length} 条消息'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleReject(BuildContext context, WidgetRef ref, String confirmationId) {
    final engine = ref.read(hostingEngineProvider);
    final pendingState = ref.read(pendingConfirmationProvider);
    final item = pendingState.items.firstWhere((i) => i.id == confirmationId);
    
    // 拒绝消息
    engine.rejectConfirmation(confirmationId);
    
    // 恢复托管状态
    engine.resumeHosting(item.conversationId);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('消息已跳过，托管已恢复'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleEdit(BuildContext context, WidgetRef ref, PendingConfirmation item) {
    final controller = TextEditingController(text: item.draftReply);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('编辑回复'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: '输入回复内容',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final engine = ref.read(hostingEngineProvider);
              engine.editAndSendConfirmation(item.id, controller.text);
              Navigator.pop(context);
              
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('消息已发送'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('发送'),
          ),
        ],
      ),
    );
  }
}

class _PendingConfirmationCard extends StatelessWidget {
  final PendingConfirmation item;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onEdit;

  const _PendingConfirmationCard({
    required this.item,
    required this.onApprove,
    required this.onReject,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5E5E5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 上下文区域
          _buildContext(),
          const SizedBox(height: 11),
          // 计划区域
          _buildPlan(),
          // 原因说明
          _buildReason(),
          const SizedBox(height: 12),
          // 操作按钮
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildContext() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F0EB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头像
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFF3E6B6B),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Center(
              child: Text(
                '对',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // 消息内容
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.6,
                  color: Color(0xFF6B6B6B),
                ),
                children: [
                  TextSpan(
                    text: '对方：${item.originalMessage}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.6,
                      color: Color(0xFF6B6B6B),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 操作类型标签
          Container(
            margin: const EdgeInsets.only(left: 10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF3E6B6B).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '回复消息',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xFF3E6B6B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlan() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "分"字印章
        Container(
          width: 21,
          height: 21,
          decoration: BoxDecoration(
            color: const Color(0xFF3E6B6B),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Center(
            child: Text(
              '分',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // AI 回复内容
        Expanded(
          child: Text(
            item.draftReply,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.65,
              color: Color(0xFF2C3E2D),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReason() {
    return Padding(
      padding: const EdgeInsets.only(left: 31, top: 6),
      child: Text(
        '依据：${item.riskReason}',
        style: const TextStyle(
          fontSize: 10.5,
          color: Color(0xFF8A8A8A),
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            text: '跳过',
            onTap: onReject,
            isGhost: true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ActionButton(
            text: '改一改',
            onTap: onEdit,
            isGhost: true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ActionButton(
            text: '通过',
            onTap: onApprove,
            isPrimary: true,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool isGhost;
  final bool isPrimary;

  const _ActionButton({
    required this.text,
    required this.onTap,
    this.isGhost = false,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isPrimary) {
      return SizedBox(
        height: 40,
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3E6B6B),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            elevation: 0,
            padding: EdgeInsets.zero,
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF3E6B6B),
          side: const BorderSide(color: Color(0xFFE5E5E5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

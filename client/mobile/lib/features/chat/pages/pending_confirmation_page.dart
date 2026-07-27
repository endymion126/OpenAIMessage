import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/hosting_engine.dart';
import '../../../core/services/pending_confirmation.dart';

/// 待确认消息页面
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
      appBar: AppBar(
        title: const Text('待确认消息'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                '暂无待确认消息',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return _PendingConfirmationCard(
                  item: item,
                  onApprove: () => _handleApprove(context, ref, item.id),
                  onReject: () => _handleReject(context, ref, item.id),
                  onEdit: () => _handleEdit(context, ref, item),
                );
              },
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

  void _handleReject(BuildContext context, WidgetRef ref, String confirmationId) {
    final engine = ref.read(hostingEngineProvider);
    engine.rejectConfirmation(confirmationId);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('消息已拒绝'),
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
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 风险等级标签
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getRiskColor(item.riskLevel).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _getRiskLabel(item.riskLevel),
                style: TextStyle(
                  fontSize: 12,
                  color: _getRiskColor(item.riskLevel),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            
            // 原始消息
            Text(
              '对方消息：',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.originalMessage,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            
            // AI 草稿
            Text(
              'AI 建议回复：',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Text(
                item.draftReply,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            const SizedBox(height: 16),
            
            // 操作按钮
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('拒绝'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('编辑'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('发送'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getRiskColor(MessageRiskLevel level) {
    switch (level) {
      case MessageRiskLevel.low:
        return Colors.green;
      case MessageRiskLevel.medium:
        return Colors.orange;
      case MessageRiskLevel.high:
        return Colors.red;
    }
  }

  String _getRiskLabel(MessageRiskLevel level) {
    switch (level) {
      case MessageRiskLevel.low:
        return '低风险';
      case MessageRiskLevel.medium:
        return '中风险';
      case MessageRiskLevel.high:
        return '高风险';
    }
  }
}

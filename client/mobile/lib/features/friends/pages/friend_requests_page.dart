import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/theme/app_theme.dart';
import '../providers/friend_provider.dart';

class FriendRequestsPage extends ConsumerStatefulWidget {
  const FriendRequestsPage({super.key});

  @override
  ConsumerState<FriendRequestsPage> createState() => _FriendRequestsPageState();
}

class _FriendRequestsPageState extends ConsumerState<FriendRequestsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(friendProvider.notifier).loadRequests());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(friendProvider);

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.warmInk),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('好友申请', style: TextStyle(color: AppColors.warmInk)),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.requests.isEmpty
              ? _buildEmptyState()
              : _buildRequestList(state.requests),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: AppColors.ink3),
          SizedBox(height: 16),
          Text('暂无好友申请', style: TextStyle(color: AppColors.ink3, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildRequestList(List requests) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        final nickname = request.nickname ?? '未知用户';
        final avatar = request.avatar as String?;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.persimmon.withOpacity(0.2),
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null
                    ? Text(nickname[0], style: const TextStyle(color: AppColors.persimmon, fontSize: 18))
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nickname, style: const TextStyle(fontSize: 16, color: AppColors.warmInk)),
                    const SizedBox(height: 4),
                    Text('请求添加你为好友', style: TextStyle(color: AppColors.ink3, fontSize: 12)),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => _rejectRequest(request.id),
                    style: TextButton.styleFrom(foregroundColor: AppColors.ink3),
                    child: const Text('拒绝'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _acceptRequest(request.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.persimmon,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('接受'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _acceptRequest(String requestId) async {
    final success = await ref.read(friendProvider.notifier).acceptRequest(requestId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已添加好友')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('操作失败，请重试')),
      );
    }
  }

  Future<void> _rejectRequest(String requestId) async {
    final success = await ref.read(friendProvider.notifier).rejectRequest(requestId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已拒绝')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('操作失败，请重试')),
      );
    }
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/network/api_client.dart';
import '../providers/friend_provider.dart';

class FriendsListPage extends ConsumerStatefulWidget {
  const FriendsListPage({super.key});

  @override
  ConsumerState<FriendsListPage> createState() => _FriendsListPageState();
}

class _FriendsListPageState extends ConsumerState<FriendsListPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(friendProvider.notifier).loadFriends());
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
        title: const Text('好友列表', style: TextStyle(color: AppColors.warmInk)),
        actions: [
          // 好友请求按钮（显示未读数量）
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.mail_outline, color: AppColors.warmInk),
                onPressed: () => context.push('/friends/requests'),
              ),
              // 未读数量角标
              if (state.requests.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.persimmon,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16),
                    child: Text(
                      '${state.requests.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.person_add, color: AppColors.warmInk),
            onPressed: () => context.push('/friends/add'),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.friends.isEmpty
              ? _buildEmptyState()
              : _buildFriendList(state.friends),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_outline, size: 64, color: AppColors.ink3),
          const SizedBox(height: 16),
          const Text('暂无好友', style: TextStyle(color: AppColors.ink3, fontSize: 16)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.push('/friends/add'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.persimmon,
              foregroundColor: Colors.white,
            ),
            child: const Text('添加好友'),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendList(List friends) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: friends.length,
      itemBuilder: (context, index) {
        final friend = friends[index];
        final displayName = friend.alias ?? friend.nickname ?? '未知用户';
        final avatar = friend.avatar as String?;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.persimmon.withOpacity(0.2),
              backgroundImage: avatar != null ? NetworkImage(avatar) : null,
              child: avatar == null
                  ? Text(displayName[0], style: const TextStyle(color: AppColors.persimmon, fontSize: 18))
                  : null,
            ),
            title: Text(displayName, style: const TextStyle(color: AppColors.warmInk)),
            subtitle: friend.alias != null
                ? Text(friend.nickname ?? '', style: const TextStyle(color: AppColors.ink3, fontSize: 12))
                : null,
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.ink3),
              onSelected: (value) => _handleAction(value, friend),
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'chat', child: Text('发消息')),
                const PopupMenuItem(value: 'alias', child: Text('设置备注')),
                const PopupMenuItem(value: 'delete', child: Text('删除好友', style: TextStyle(color: Colors.red))),
              ],
            ),
            onTap: () => _startChat(friend.friendId),
          ),
        );
      },
    );
  }

  void _handleAction(String action, dynamic friend) {
    switch (action) {
      case 'chat':
        _startChat(friend.friendId);
        break;
      case 'alias':
        _setAlias(friend.friendId, friend.alias ?? '');
        break;
      case 'delete':
        _deleteFriend(friend.friendId, friend.nickname ?? '');
        break;
    }
  }

  void _startChat(String? friendId) async {
    if (friendId == null) return;
    
    try {
      // 调用后端 API 获取或创建会话
      final dio = ref.read(apiClientProvider);
      final response = await dio.post(
        '/v1/conversations/direct',
        data: {'friend_id': friendId},
      );
      
      final conversationId = response.data['id'] as String?;
      if (conversationId != null) {
        // 跳转到聊天页面
        if (mounted) {
          context.push('/chat/$conversationId');
        }
      }
    } catch (e) {
      debugPrint('创建会话失败: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('创建会话失败，请重试')),
        );
      }
    }
  }

  Future<void> _setAlias(String friendId, String currentAlias) async {
    final controller = TextEditingController(text: currentAlias);
    final alias = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('设置备注'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '请输入备注名'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (alias != null && alias.isNotEmpty) {
      await ref.read(friendProvider.notifier).setAlias(friendId, alias);
    }
  }

  Future<void> _deleteFriend(String friendId, String nickname) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除好友'),
        content: Text('确定要删除好友 $nickname 吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(friendProvider.notifier).deleteFriend(friendId);
    }
  }
}
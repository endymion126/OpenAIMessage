import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/group_repository.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/state/conversation_state.dart';
import '../../friends/providers/friend_provider.dart';

/// 创建群聊页面
class CreateGroupPage extends ConsumerStatefulWidget {
  const CreateGroupPage({super.key});

  @override
  ConsumerState<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends ConsumerState<CreateGroupPage> {
  final _nameController = TextEditingController();
  final Set<String> _selectedFriends = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 加载好友列表
    Future.microtask(() {
      ref.read(friendProvider.notifier).loadFriends();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final friendState = ref.watch(friendProvider);
    final friends = friendState.friends;

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2D2D2D)),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          '创建群聊',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D2D2D),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _selectedFriends.isEmpty || _isLoading
                ? null
                : _createGroup,
            child: Text(
              '创建',
              style: TextStyle(
                fontSize: 16,
                color: _selectedFriends.isEmpty || _isLoading
                    ? const Color(0xFFCCCCCC)
                    : const Color(0xFFE88B6B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 群名称输入
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: '群名称（选填）',
                hintStyle: TextStyle(color: Color(0xFF999999)),
                border: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 16),
            ),
          ),

          // 提示
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: Color(0xFF999999)),
                const SizedBox(width: 8),
                Text(
                  '已选择 ${_selectedFriends.length} 位好友',
                  style: const TextStyle(fontSize: 14, color: Color(0xFF999999)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 好友列表
          Expanded(
            child: friendState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : friends.isEmpty
                    ? const Center(
                        child: Text(
                          '暂无好友，请先添加好友',
                          style: TextStyle(color: Color(0xFF999999)),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: friends.length,
                        itemBuilder: (context, index) {
                          final friend = friends[index];
                          final isSelected = _selectedFriends.contains(friend.friendId);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFE88B6B),
                                child: Text(
                                  friend.nickname.isNotEmpty ? friend.nickname[0] : 'U',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                friend.nickname,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: Checkbox(
                                value: isSelected,
                                activeColor: const Color(0xFFE88B6B),
                                onChanged: (value) {
                                  setState(() {
                                    if (value == true) {
                                      _selectedFriends.add(friend.friendId);
                                    } else {
                                      _selectedFriends.remove(friend.friendId);
                                    }
                                  });
                                },
                              ),
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedFriends.remove(friend.friendId);
                                  } else {
                                    _selectedFriends.add(friend.friendId);
                                  }
                                });
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _createGroup() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final result = await ref.read(groupRepositoryProvider).createGroup(
        name: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
        memberIds: _selectedFriends.toList(),
      );

      // 刷新会话列表
      ref.read(conversationListProvider.notifier).refresh();

      // 跳转到群聊页面
      if (mounted) {
        context.go('/chat/${result['id']}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('创建失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
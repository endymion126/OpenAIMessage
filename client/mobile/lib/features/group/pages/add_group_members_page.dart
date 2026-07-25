import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/group_repository.dart';
import '../../../core/state/auth_state.dart';
import '../../../features/friends/providers/friend_provider.dart';
import '../../../features/friends/models/friendship.dart';
import '../../../shared/theme/app_theme.dart';

/// 添加群成员页面
class AddGroupMembersPage extends ConsumerStatefulWidget {
  final String conversationId;

  const AddGroupMembersPage({
    super.key,
    required this.conversationId,
  });

  @override
  ConsumerState<AddGroupMembersPage> createState() => _AddGroupMembersPageState();
}

class _AddGroupMembersPageState extends ConsumerState<AddGroupMembersPage> {
  final Set<String> _selectedFriends = {};
  bool _isLoading = false;
  Set<String>? _existingMemberIds;

  @override
  void initState() {
    super.initState();
    _loadExistingMembers();
  }

  Future<void> _loadExistingMembers() async {
    try {
      final response = await ref.read(groupRepositoryProvider).getGroupMembers(widget.conversationId);
      final members = response['members'] as List<dynamic>? ?? [];
      setState(() {
        _existingMemberIds = members.map((m) => m['user_id'] as String).toSet();
      });
    } catch (e) {
      print('加载群成员失败: $e');
      setState(() {
        _existingMemberIds = {};
      });
    }
  }

  Future<void> _addMembers() async {
    if (_selectedFriends.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择要添加的成员')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(groupRepositoryProvider).addGroupMembers(
        widget.conversationId,
        _selectedFriends.toList(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('成员已添加')),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('添加失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final currentUserId = authState is AuthAuthenticated ? authState.user.id : '';

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        elevation: 0,
        title: const Text(
          '添加成员',
          style: TextStyle(
            fontFamily: 'NotoSerifSC',
            fontWeight: FontWeight.w700,
            color: AppColors.warmInk,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading || _selectedFriends.isEmpty ? null : _addMembers,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    '添加(${_selectedFriends.length})',
                    style: TextStyle(
                      color: _selectedFriends.isEmpty ? AppColors.ink3 : AppColors.cinnabar,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ],
      ),
      body: _existingMemberIds == null
          ? const Center(child: CircularProgressIndicator())
          : _buildFriendList(currentUserId),
    );
  }

  Widget _buildFriendList(String currentUserId) {
    final friendState = ref.watch(friendProvider);

    if (friendState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (friendState.error != null) {
      return Center(
        child: Text('加载失败: ${friendState.error}', style: const TextStyle(color: AppColors.ink3)),
      );
    }

    final friends = friendState.friends;

    // 过滤掉已在群内的成员和自己
    final availableFriends = friends.where((friend) {
      if (friend.friendId == currentUserId) return false;
      if (_existingMemberIds!.contains(friend.friendId)) return false;
      return true;
    }).toList();

    if (availableFriends.isEmpty) {
      return const Center(
        child: Text(
          '没有可添加的好友',
          style: TextStyle(color: AppColors.ink3),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: availableFriends.length,
      itemBuilder: (context, index) {
        final friend = availableFriends[index];
        final isSelected = _selectedFriends.contains(friend.friendId);

        return _buildFriendItem(friend, isSelected);
      },
    );
  }

  Widget _buildFriendItem(Friendship friend, bool isSelected) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.cinnabar : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            if (isSelected) {
              _selectedFriends.remove(friend.friendId);
            } else {
              _selectedFriends.add(friend.friendId);
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            // 头像
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.amber.withOpacity(0.3),
                borderRadius: BorderRadius.circular(24),
              ),
              child: friend.avatar != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.network(
                        friend.avatar!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.person,
                          color: AppColors.warmInk,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.person,
                      color: AppColors.warmInk,
                    ),
            ),
            const SizedBox(width: 12),
            // 昵称
            Expanded(
              child: Text(
                friend.displayName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.warmInk,
                ),
              ),
            ),
            // 选择框
            Checkbox(
              value: isSelected,
              activeColor: AppColors.cinnabar,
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
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/group_repository.dart';
import '../../../core/state/auth_state.dart';
import '../../../shared/theme/app_theme.dart';

/// 群聊设置页面
class GroupSettingsPage extends ConsumerStatefulWidget {
  final String conversationId;
  final String groupName;
  final bool isOwner;

  const GroupSettingsPage({
    super.key,
    required this.conversationId,
    required this.groupName,
    required this.isOwner,
  });

  @override
  ConsumerState<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends ConsumerState<GroupSettingsPage> {
  late TextEditingController _nameController;
  bool _isLoading = false;
  bool _loadingMembers = true;
  List<Map<String, dynamic>> _members = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.groupName);
    _loadMembers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loadingMembers = true;
      _error = null;
    });

    try {
      final response = await ref.read(groupRepositoryProvider).getGroupMembers(widget.conversationId);
      final members = response['members'] as List<dynamic>? ?? [];
      setState(() {
        _members = members.cast<Map<String, dynamic>>();
        _loadingMembers = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loadingMembers = false;
      });
    }
  }

  Future<void> _updateGroupName() async {
    if (!widget.isOwner) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('只有群主才能修改群名')),
      );
      return;
    }

    final newName = _nameController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('群名不能为空')),
      );
      return;
    }

    if (newName == widget.groupName) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(groupRepositoryProvider).updateGroup(
        conversationId: widget.conversationId,
        name: newName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('群名已更新')),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('更新失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _removeMember(String userId, String nickname) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('移除成员'),
        content: Text('确定要将 $nickname 移出群聊吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.cinnabar),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(groupRepositoryProvider).removeChatMember(
        widget.conversationId,
        userId,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已移除')),
        );
        _loadMembers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('移除失败: $e')),
        );
      }
    }
  }

  Future<void> _quitGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出群聊'),
        content: const Text('确定要退出群聊吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.cinnabar),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(groupRepositoryProvider).quitGroup(widget.conversationId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已退出群聊')),
        );
        // 返回到首页
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('退出失败: $e')),
        );
      }
    }
  }

  Future<void> _dissolveGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('解散群聊'),
        content: const Text('确定要解散群聊吗？解散后所有成员将被移出，且无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.cinnabar),
            child: const Text('确定解散'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(groupRepositoryProvider).dissolveGroup(widget.conversationId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('群聊已解散')),
        );
        // 返回到首页
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('解散失败: $e')),
        );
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
          '群聊设置',
          style: TextStyle(
            fontFamily: 'NotoSerifSC',
            fontWeight: FontWeight.w700,
            color: AppColors.warmInk,
          ),
        ),
        actions: [
          if (widget.isOwner)
            TextButton(
              onPressed: _isLoading ? null : _updateGroupName,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('保存'),
            ),
        ],
      ),
      body: ListView(
        children: [
          // 群名
          _buildGroupNameSection(),
          
          const Divider(height: 32),
          
          // 成员列表
          _buildMembersSection(currentUserId),
          
          const Divider(height: 32),
          
          // 底部操作
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildGroupNameSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '群名称',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.warmInk,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            enabled: widget.isOwner,
            decoration: InputDecoration(
              hintText: '请输入群名',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cinnabar),
              ),
              suffixIcon: widget.isOwner
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: AppColors.ink3),
                      onPressed: () => _nameController.clear(),
                    )
                  : null,
            ),
          ),
          if (!widget.isOwner)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '只有群主才能修改群名',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.ink3,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMembersSection(String currentUserId) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '群成员 (${_members.length}人)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.warmInk,
                ),
              ),
              if (widget.isOwner)
                TextButton.icon(
                  onPressed: () async {
                    final result = await context.push<bool>(
                      '/group/${widget.conversationId}/members/add',
                    );
                    if (result == true) {
                      _loadMembers();
                    }
                  },
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('添加'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          
          if (_loadingMembers)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Center(
              child: Text('加载失败: $_error', style: const TextStyle(color: AppColors.ink3)),
            )
          else if (_members.isEmpty)
            const Center(
              child: Text('暂无成员', style: TextStyle(color: AppColors.ink3)),
            )
          else
            ...(_members.map((member) => _buildMemberItem(member, currentUserId))),
        ],
      ),
    );
  }

  Widget _buildMemberItem(Map<String, dynamic> member, String currentUserId) {
    final userId = member['user_id'] as String? ?? '';
    final nickname = member['nickname'] as String? ?? '未知用户';
    final avatar = member['avatar'] as String?;
    final role = member['role'] as String? ?? 'member';
    final isOwner = role == 'owner';
    final isMe = userId == currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // 头像
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.amber.withOpacity(0.3),
              borderRadius: BorderRadius.circular(22),
            ),
            child: avatar != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      avatar,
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
          
          // 昵称和角色
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nickname,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.warmInk,
                  ),
                ),
                if (isOwner)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '群主',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.amber,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // 移除按钮（群主可操作，但不能移除自己和群主）
          if (widget.isOwner && !isOwner && !isMe)
            TextButton(
              onPressed: () => _removeMember(userId, nickname),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.cinnabar,
              ),
              child: const Text('移除'),
            ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 群主：解散群聊
          if (widget.isOwner)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _dissolveGroup,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.cinnabar,
                  side: const BorderSide(color: AppColors.cinnabar),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '解散群聊',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          
          // 普通成员：退出群聊
          if (!widget.isOwner)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _quitGroup,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.cinnabar,
                  side: const BorderSide(color: AppColors.cinnabar),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '退出群聊',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
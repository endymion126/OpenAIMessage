import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/group_repository.dart';
import '../../../core/state/auth_state.dart';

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

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.groupName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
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
        context.pop(true); // 返回 true 表示已更新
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('群聊设置'),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '群名称',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  enabled: widget.isOwner,
                  decoration: InputDecoration(
                    hintText: '请输入群名',
                    border: const OutlineInputBorder(),
                    suffixIcon: widget.isOwner
                        ? IconButton(
                            icon: const Icon(Icons.clear),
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
                            color: Colors.grey,
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
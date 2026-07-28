import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/components.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/state/conversation_state.dart';
import '../../../core/models/conversation.dart';
import '../../../core/services/pending_confirmation.dart';

/// 会话列表页面
/// 设计稿：04-home.html
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _isSearching = false;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // 加载会话列表
    Future.microtask(() {
      ref.read(conversationListProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conversationState = ref.watch(conversationListProvider);
    final authState = ref.watch(authStateProvider);
    final pendingState = ref.watch(pendingConfirmationProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;
    
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      body: SafeArea(
        child: Column(
          children: [
            // 顶部栏
            _buildHeader(user),
            
            // 搜索框
            _isSearching ? _buildSearchInput() : _buildSearchBar(),
            
            // 会话列表
            Expanded(
              child: _buildConversationList(conversationState, pendingState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          // 用户头像
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE88B6B),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(
              child: Text(
                user?.nickname?.isNotEmpty == true ? user!.nickname![0] : '我',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // 标题
          const Expanded(
            child: Text(
              '消息',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
          ),
          // 右侧按钮
          IconButton(
            icon: const Icon(Icons.search, color: Color(0xFF666666)),
            onPressed: () {
              setState(() {
                _isSearching = true;
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.add_circle_outline, color: Color(0xFF666666)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: Colors.white,
            elevation: 4,
            shadowColor: Colors.black.withOpacity(0.1),
            offset: const Offset(-12, 50),
            onSelected: (value) {
              switch (value) {
                case 'add_friend':
                  context.push('/friends/add');
                  break;
                case 'create_group':
                  context.push('/group/create');
                  break;
                case 'contacts':
                  context.push('/friends');
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'add_friend',
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5E6D8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.person_add, size: 20, color: Color(0xFFD4944A)),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '添加好友',
                      style: TextStyle(fontSize: 15, color: Color(0xFF2D2D2D)),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'create_group',
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F0F8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.group_add, size: 20, color: Color(0xFF6B8EE8)),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '创建群聊',
                      style: TextStyle(fontSize: 15, color: Color(0xFF2D2D2D)),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'contacts',
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F5E8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.contacts, size: 20, color: Color(0xFF8BC36B)),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '通讯录',
                      style: TextStyle(fontSize: 15, color: Color(0xFF2D2D2D)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isSearching = true;
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE5E5E5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: Color(0xFF999999), size: 20),
            const SizedBox(width: 8),
            Text(
              '搜索',
              style: TextStyle(
                color: const Color(0xFF999999),
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSearchInput() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE88B6B).withOpacity(0.15),
            blurRadius: 8,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Color(0xFF999999), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: true,
              cursorColor: const Color(0xFFE88B6B),
              decoration: InputDecoration(
                hintText: '搜索聊天',
                hintStyle: const TextStyle(color: Color(0xFF999999), fontSize: 15),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 15, color: Color(0xFF2D2D2D)),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                child: const Icon(Icons.close, color: Color(0xFF999999), size: 18),
              ),
            ),
          GestureDetector(
            onTap: () {
              _searchController.clear();
              _searchFocusNode.unfocus();
              setState(() {
                _isSearching = false;
                _searchQuery = '';
              });
            },
            child: Container(
              padding: const EdgeInsets.only(left: 8, right: 16),
              child: const Text(
                '取消',
                style: TextStyle(color: Color(0xFFE88B6B), fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList(ConversationListState state, PendingConfirmationState pendingState) {
    if (state.isLoading && state.conversations.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    // 搜索过滤
    final conversations = _searchQuery.isEmpty
        ? state.conversations
        : state.conversations.where((c) {
            final query = _searchQuery.toLowerCase();
            return c.displayName.toLowerCase().contains(query) ||
                   (c.lastMessage?.toLowerCase().contains(query) ?? false);
          }).toList();

    if (conversations.isEmpty) {
      return _searchQuery.isEmpty 
          ? _buildEmptyState() 
          : _buildNoSearchResult();
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(conversationListProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: conversations.length,
        itemBuilder: (context, index) {
          final conversation = conversations[index];
          final pendingCount = pendingState.countForConversation(conversation.id);
          return _buildConversationItem(conversation, pendingCount);
        },
      ),
    );
  }
  
  Widget _buildNoSearchResult() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: const Color(0xFFCCCCCC),
          ),
          const SizedBox(height: 16),
          Text(
            '未找到相关聊天',
            style: TextStyle(
              fontSize: 16,
              color: const Color(0xFF999999),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationItem(Conversation conversation, int pendingCount) {
    final lastMessageTime = conversation.lastMessageTime != null
        ? DateFormat('HH:mm').format(conversation.lastMessageTime!)
        : '';

    return GestureDetector(
      onTap: () {
        context.push('/chat/${conversation.id}');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // 头像
            Stack(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: conversation.type == 'group' 
                        ? const Color(0xFF6B8EE8)  // 群聊使用蓝色
                        : _getAvatarColor(conversation.id),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Center(
                    child: conversation.type == 'group'
                        ? const Icon(Icons.group, color: Colors.white, size: 28)
                        : Text(
                            conversation.displayName.isNotEmpty ? conversation.displayName[0] : '群',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                // 群聊成员数
                if (conversation.type == 'group' && conversation.memberCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE88B6B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${conversation.memberCount}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                // 托管标识
                if (conversation.isHosted)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE88B6B),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.smart_toy,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            // 消息内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D2D2D),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // 待确认标识
                      if (pendingCount > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE88B6B).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '需要你接管',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFFE88B6B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      // 托管标识
                      if (conversation.isHosted && conversation.hostingAgentName != null)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5E6D8),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            conversation.hostingAgentName!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFD4944A),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // 会话总结或最后消息
                  if (conversation.summary != null && conversation.summary!.isNotEmpty)
                    Row(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(right: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B8EE8).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'AI 摘要',
                            style: TextStyle(
                              fontSize: 9,
                              color: Color(0xFF6B8EE8),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            conversation.summary!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF666666),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      conversation.lastMessage ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF999999),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // 时间和未读数
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  lastMessageTime,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF999999),
                  ),
                ),
                const SizedBox(height: 4),
                if (conversation.unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE88B6B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      conversation.unreadCount > 99 ? '99+' : '${conversation.unreadCount}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 64,
            color: const Color(0xFFCCCCCC),
          ),
          const SizedBox(height: 16),
          Text(
            '暂无会话',
            style: TextStyle(
              fontSize: 16,
              color: const Color(0xFF999999),
            ),
          ),
        ],
      ),
    );
  }

  Color _getAvatarColor(String id) {
    final colors = [
      const Color(0xFFE88B6B),
      const Color(0xFFD4944A),
      const Color(0xFF6B8EE8),
      const Color(0xFF8BC36B),
      const Color(0xFFB36BE8),
    ];
    final index = id.hashCode % colors.length;
    return colors[index.abs()];
  }
}
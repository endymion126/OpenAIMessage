import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/theme/app_theme.dart';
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
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildNavbar(user),
            if (_isSearching) _buildSearchInput(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(conversationListProvider.notifier).refresh(),
                child: _buildConversationList(conversationState, pendingState),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 顶部导航栏
  /// 设计：标题"消息"(22px serif)，右侧：小头像(32px) + 搜索图标 + 加号图标
  Widget _buildNavbar(user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Row(
        children: [
          const Text(
            '消息',
            style: TextStyle(
              fontFamily: 'NotoSerifSC',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2D2016),
            ),
          ),
          const Spacer(),
          // 小头像
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFE86A3C), // persimmon
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                user?.nickname?.isNotEmpty == true ? user!.nickname![0] : '澄',
                style: const TextStyle(
                  fontFamily: 'NotoSerifSC',
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          // 搜索图标
          GestureDetector(
            onTap: () {
              setState(() {
                _isSearching = true;
              });
            },
            child: CustomPaint(
              size: const Size(24, 24),
              painter: _SearchIconPainter(),
            ),
          ),
          const SizedBox(width: 9),
          // 加号图标
          GestureDetector(
            onTap: () => _showAddMenu(),
            child: CustomPaint(
              size: const Size(24, 24),
              painter: _PlusIconPainter(),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFDF8F3),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildMenuItem(
              icon: Icons.person_add,
              iconBg: const Color(0xFFFEF0EC),
              iconColor: const Color(0xFFD4944A),
              label: '添加好友',
              onTap: () {
                Navigator.pop(context);
                context.push('/friends/add');
              },
            ),
            const SizedBox(height: 12),
            _buildMenuItem(
              icon: Icons.group_add,
              iconBg: const Color(0xFFE8F0F8),
              iconColor: const Color(0xFF6B8EE8),
              label: '创建群聊',
              onTap: () {
                Navigator.pop(context);
                context.push('/group/create');
              },
            ),
            const SizedBox(height: 12),
            _buildMenuItem(
              icon: Icons.contacts,
              iconBg: const Color(0xFFF0F5E8),
              iconColor: const Color(0xFF8BC36B),
              label: '通讯录',
              onTap: () {
                Navigator.pop(context);
                context.push('/friends');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF2D2016),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList(ConversationListState state, PendingConfirmationState pendingState) {
    if (state.isLoading && state.conversations.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.cinnabar),
      );
    }

    final allConversations = state.conversations;
    
    // 搜索过滤
    final conversations = _searchQuery.isEmpty
        ? allConversations
        : allConversations.where((c) {
            final query = _searchQuery.toLowerCase();
            return c.displayName.toLowerCase().contains(query) ||
                   (c.lastMessage?.toLowerCase().contains(query) ?? false);
          }).toList();

    if (conversations.isEmpty) {
      return _searchQuery.isEmpty ? _buildEmptyState() : _buildNoSearchResult();
    }

    // 分类：托管中 / 需要接管 / 普通
    final activeConvs = conversations.where((c) => c.isHosted || c.needsTakeover).toList();
    final normalConvs = conversations.where((c) => !c.isHosted && !c.needsTakeover).toList();

    // 统计分身数据
    final hostedCount = activeConvs.where((c) => c.isHosted).length;
    final pendingTotal = pendingState.items.length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        // AI 状态卡片
        if (hostedCount > 0 || pendingTotal > 0)
          _buildAIStatusCard(hostedCount, pendingTotal),

        // 进行中 section
        if (activeConvs.isNotEmpty) ...[
          _buildSectionHeader('进行中', '全部会话'),
          ...activeConvs.map((c) => _buildConversationItem(c, pendingState.countForConversation(c.id))),
        ],

        // 分身已处理 / 普通会话 section
        if (normalConvs.isNotEmpty) ...[
          _buildSectionHeader(
            hostedCount > 0 ? '分身已处理' : '全部会话',
            hostedCount > 0 ? '查看日报' : null,
          ),
          ...normalConvs.map((c) => _buildConversationItem(c, pendingState.countForConversation(c.id))),
        ],
      ],
    );
  }

  /// AI 分身状态卡片
  /// 设计：深色背景，脉冲点，分身工作统计
  Widget _buildAIStatusCard(int hostedCount, int pendingTotal) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      padding: const EdgeInsets.fromLTRB(17, 15, 17, 15),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2016),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          // 脉冲点
          Container(
            width: 9,
            height: 9,
            decoration: const BoxDecoration(
              color: Color(0xFF7BC79F),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 14),
          // 文字
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$hostedCount 个分身正在为你工作',
                  style: const TextStyle(
                    fontFamily: 'NotoSerifSC',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFF5EFE4),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '今日已代聊 27 条 · $pendingTotal 条待你确认 · 0 次接管请求',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFB9AC9A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // 日报按钮
          GestureDetector(
            onTap: () {
              // TODO: 跳转日报
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x59F5EFE4)),
              ),
              child: const Text(
                '日报',
                style: TextStyle(fontSize: 12, color: Color(0xFFF5EFE4)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Section 标题
  Widget _buildSectionHeader(String title, String? actionText) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'NotoSerifSC',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2D2016),
            ),
          ),
          const Spacer(),
          if (actionText != null)
            GestureDetector(
              onTap: () {},
              child: Text(
                actionText,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF6B5341),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 会话列表项
  /// 设计：avatar(50x50) + name + tag + preview + time + badge
  Widget _buildConversationItem(Conversation conversation, int pendingCount) {
    final lastMessageTime = conversation.lastMessageTime != null
        ? _formatTime(conversation.lastMessageTime!)
        : '';

    final isHosted = conversation.isHosted;
    final needsTakeover = conversation.needsTakeover;
    final hasSummary = conversation.summary != null && conversation.summary!.isNotEmpty;

    return GestureDetector(
      onTap: () {
        if (needsTakeover && pendingCount > 0) {
          context.push('/pending-confirmations/${conversation.id}');
        } else {
          context.push('/chat/${conversation.id}');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        child: Row(
          children: [
            // 头像
            _buildAvatar(conversation),
            const SizedBox(width: 13),
            // 中间内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 第一行：名字 + 标签
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.displayName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF2D2016),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isHosted && conversation.hostingAgentName != null)
                        _buildHostedTag(conversation.hostingAgentName!),
                      if (needsTakeover)
                        _buildTakeoverChip(),
                      if (hasSummary && !isHosted && !needsTakeover)
                        _buildSummaryChip(),
                    ],
                  ),
                  const SizedBox(height: 3),
                  // 第二行：消息预览
                  _buildPreview(conversation, isHosted),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // 右侧：时间 + badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  lastMessageTime,
                  style: const TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 11,
                    color: Color(0xFFA68B76),
                  ),
                ),
                const SizedBox(height: 5),
                if (conversation.unreadCount > 0)
                  _buildBadge(conversation.unreadCount)
                else if (conversation.isMuted)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.notifications_off_outlined,
                      size: 15,
                      color: Color(0xFFA68B76),
                    ),
                  )
                else
                  const SizedBox(width: 18, height: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(Conversation conversation) {
    final isGroup = conversation.type == 'group';
    final colorStr = conversation.avatarColor;
    final Color bgColor;
    if (colorStr != null && colorStr.isNotEmpty) {
      final hex = colorStr.replaceAll('0x', '').replaceAll('0X', '');
      bgColor = Color(int.parse('FF$hex', radix: 16));
    } else {
      bgColor = _getAvatarColor(conversation.id);
    }

    final borderRadius = isGroup ? BorderRadius.circular(16) : BorderRadius.circular(25);

    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: borderRadius,
      ),
      child: Center(
        child: isGroup
            ? const Icon(Icons.group, color: Colors.white, size: 24)
            : Text(
                conversation.displayName.isNotEmpty ? conversation.displayName[0] : '?',
                style: const TextStyle(
                  fontFamily: 'NotoSerifSC',
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  /// 托管标签：小印章 + "XX分身托管中"
  Widget _buildHostedTag(String agentName) {
    return Container(
      margin: const EdgeInsets.only(left: 7),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF6EF),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 小印章
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: const Color(0xFFD4944A),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 3),
          Text(
            '${agentName}分身托管中',
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF6B5030),
            ),
          ),
        ],
      ),
    );
  }

  /// 需要接管标签
  Widget _buildTakeoverChip() {
    return Container(
      margin: const EdgeInsets.only(left: 7),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF0EC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFF5D0C4)),
      ),
      child: const Text(
        '需要你接管',
        style: TextStyle(
          fontSize: 10,
          color: Color(0xFFD4483A),
        ),
      ),
    );
  }

  /// AI 摘要标签
  Widget _buildSummaryChip() {
    return Container(
      margin: const EdgeInsets.only(left: 7),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF8F3),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFF0E4D6)),
      ),
      child: const Text(
        'AI 摘要',
        style: TextStyle(
          fontSize: 10,
          color: Color(0xFF6B5341),
        ),
      ),
    );
  }

  /// 消息预览
  Widget _buildPreview(Conversation conversation, bool isHosted) {
    if (isHosted && conversation.lastMessage != null) {
      return Row(
        children: [
          const Text(
            '分身:',
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF8B6B4A),
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Text(
              conversation.lastMessage!,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF6B5341),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    if (conversation.summary != null && conversation.summary!.isNotEmpty) {
      return Text(
        conversation.summary!,
        style: const TextStyle(
          fontSize: 12.5,
          color: Color(0xFF6B5341),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Text(
      conversation.lastMessage ?? '',
      style: const TextStyle(
        fontSize: 12.5,
        color: Color(0xFF6B5341),
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// 未读消息 badge
  Widget _buildBadge(int count) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFD4483A),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Center(
        child: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 10.5,
            color: Colors.white,
          ),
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
          const Text(
            '暂无会话',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFFA68B76),
            ),
          ),
        ],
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
            '未找到"${_searchQuery}"',
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFFA68B76),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchInput() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF8F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0E4D6)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            size: 20,
            color: Color(0xFFA68B76),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: '搜索会话...',
                hintStyle: TextStyle(
                  color: Color(0xFFA68B76),
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF2D2016),
              ),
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
              child: const Icon(
                Icons.close,
                size: 18,
                color: Color(0xFFA68B76),
              ),
            ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              setState(() {
                _isSearching = false;
                _searchQuery = '';
                _searchController.clear();
              });
            },
            child: const Text(
              '取消',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFFD4944A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 格式化时间
  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inDays == 0) {
      return DateFormat('HH:mm').format(time);
    } else if (diff.inDays == 1) {
      return '昨天';
    } else if (diff.inDays < 7) {
      const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      return weekdays[time.weekday - 1];
    } else {
      return DateFormat('MM/dd').format(time);
    }
  }

  Color _getAvatarColor(String id) {
    final colors = [
      const Color(0xFF7A4C5B),
      const Color(0xFF3E6B6B),
      const Color(0xFF8A6A3B),
      const Color(0xFF5B7A4C),
      const Color(0xFF4C5B7A),
      const Color(0xFF7A5B4C),
      const Color(0xFF6B3E6B),
      const Color(0xFF3E6B5B),
    ];
    final index = id.hashCode.abs() % colors.length;
    return colors[index];
  }
}

/// 搜索图标 painter
class _SearchIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2D2016)
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // 圆
    canvas.drawCircle(
      Offset(size.width * 0.46, size.height * 0.46),
      size.width * 0.29,
      paint,
    );
    // 线
    canvas.drawLine(
      Offset(size.width * 0.83, size.height * 0.83),
      Offset(size.width * 0.68, size.height * 0.68),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 加号图标 painter
class _PlusIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2D2016)
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final halfLen = size.width * 0.29;

    // 竖线
    canvas.drawLine(
      Offset(center.dx, center.dy - halfLen),
      Offset(center.dx, center.dy + halfLen),
      paint,
    );
    // 横线
    canvas.drawLine(
      Offset(center.dx - halfLen, center.dy),
      Offset(center.dx + halfLen, center.dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

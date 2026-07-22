import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 消息首页
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('消息'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: 搜索
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () {
              // TODO: 新建会话
            },
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
  
  Widget _buildBody() {
    // TODO: 从provider获取会话列表
    final conversations = <Map<String, dynamic>>[
      {
        'id': 'c_1',
        'name': '沈知遥',
        'avatar': '遥',
        'last_message': '好的，明天见！',
        'time': '21:30',
        'unread': 0,
        'hosted': true,
        'agent_name': '商务分身',
      },
      {
        'id': 'c_2',
        'name': '林小满',
        'avatar': '满',
        'last_message': '周末露营去哪里？',
        'time': '18:45',
        'unread': 3,
        'hosted': false,
      },
      {
        'id': 'c_3',
        'name': '周末露营小分队',
        'avatar': '群',
        'last_message': '[图片]',
        'time': '昨天',
        'unread': 12,
        'hosted': true,
        'agent_name': '兴趣分身',
      },
    ];
    
    if (conversations.isEmpty) {
      return _buildEmptyState();
    }
    
    return ListView.builder(
      itemCount: conversations.length + 1, // +1 for AI status card
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildAIStatusCard();
        }
        final conv = conversations[index - 1];
        return _buildConversationItem(conv);
      },
    );
  }
  
  Widget _buildAIStatusCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD4944A), Color(0xFFE8A050)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.smart_toy,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '分身工作中',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '托管 5 个会话 · 今日代聊 27 条',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '管理',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildConversationItem(Map<String, dynamic> conv) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: conv['hosted'] == true 
            ? const Color(0xFFD4944A) 
            : const Color(0xFFE88B6B),
        child: Text(
          conv['avatar'],
          style: const TextStyle(color: Colors.white),
        ),
      ),
      title: Row(
        children: [
          Text(conv['name']),
          if (conv['hosted'] == true)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFD4944A).withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                conv['agent_name'],
                style: const TextStyle(
                  color: Color(0xFFD4944A),
                  fontSize: 10,
                ),
              ),
            ),
        ],
      ),
      subtitle: Text(
        conv['last_message'],
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            conv['time'],
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          if (conv['unread'] > 0)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFD4483A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${conv['unread']}',
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
        ],
      ),
      onTap: () {
        // context.go('/chat/${conv['id']}');
      },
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
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            '暂无消息',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
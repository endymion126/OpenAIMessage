/// 路由配置
/// 
/// 使用 go_router 实现声明式路由
/// 支持深链接和动态路由

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/pages/login_page.dart';
import '../features/auth/pages/register_page.dart';
import '../features/chat/pages/home_page.dart';
import '../features/chat/pages/chat_page.dart';
import '../features/agents/pages/agents_page.dart';
import '../features/moments/pages/moments_page.dart';
import '../features/relationships/pages/health_page.dart';
import '../features/settings/pages/settings_page.dart';

/// 路由提供者
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    debugLogDiagnostics: true,
    routes: [
      // 认证路由
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      
      // 主导航 - Shell Route (带底部TabBar)
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (context, state) => const HomePage(),
          ),
          GoRoute(
            path: '/relationships',
            name: 'relationships',
            builder: (context, state) => const HealthPage(),
          ),
          GoRoute(
            path: '/moments',
            name: 'moments',
            builder: (context, state) => const MomentsPage(),
          ),
          GoRoute(
            path: '/agents',
            name: 'agents',
            builder: (context, state) => const AgentsPage(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
      
      // 聊天详情页
      GoRoute(
        path: '/chat/:conversationId',
        name: 'chat',
        builder: (context, state) {
          final conversationId = state.pathParameters['conversationId']!;
          return ChatPage(conversationId: conversationId);
        },
      ),
      
      // 分身详情页
      GoRoute(
        path: '/agents/:agentId',
        name: 'agent-detail',
        builder: (context, state) {
          final agentId = state.pathParameters['agentId']!;
          return AgentDetailPage(agentId: agentId);
        },
      ),
    ],
    
    // 错误处理
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('页面不存在: ${state.error}'),
      ),
    ),
  );
});

/// 主导航容器 (底部TabBar)
class MainShell extends StatelessWidget {
  final Widget child;
  
  const MainShell({super.key, required this.child});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: const MainBottomBar(),
    );
  }
}

/// 底部导航栏
class MainBottomBar extends StatelessWidget {
  const MainBottomBar({super.key});
  
  int _getCurrentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location == '/home') return 0;
    if (location == '/relationships') return 1;
    if (location == '/moments') return 2;
    if (location == '/agents') return 3;
    if (location == '/settings') return 4;
    return 0;
  }
  
  @override
  Widget build(BuildContext context) {
    final currentIndex = _getCurrentIndex(context);
    
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: (index) {
        final routes = ['/home', '/relationships', '/moments', '/agents', '/settings'];
        context.go(routes[index]);
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.chat_bubble_outline),
          selectedIcon: Icon(Icons.chat_bubble),
          label: '消息',
        ),
        NavigationDestination(
          icon: Icon(Icons.favorite_outline),
          selectedIcon: Icon(Icons.favorite),
          label: '关系',
        ),
        NavigationDestination(
          icon: Icon(Icons.explore_outline),
          selectedIcon: Icon(Icons.explore),
          label: '轻友圈',
        ),
        NavigationDestination(
          icon: Icon(Icons.smart_toy_outlined),
          selectedIcon: Icon(Icons.smart_toy),
          label: '分身',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: '我的',
        ),
      ],
    );
  }
}

// 占位页面 (后续实现)
class AgentDetailPage extends StatelessWidget {
  final String agentId;
  const AgentDetailPage({super.key, required this.agentId});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('分身详情')),
      body: Center(child: Text('Agent ID: $agentId')),
    );
  }
}
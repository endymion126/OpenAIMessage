import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../../features/auth/pages/welcome_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/onboarding/pages/create_agent_page.dart';
import '../../features/onboarding/pages/byok_config_list_page.dart';
import '../../features/onboarding/pages/add_provider_page.dart';
import '../../features/onboarding/pages/config_success_page.dart';
import '../../features/chat/pages/home_page.dart';
import '../../features/chat/pages/chat_page.dart';
import '../../features/chat/pages/pending_confirmation_page.dart';
import '../../features/agents/pages/agents_page.dart';
import '../../features/agents/pages/agent_edit_page.dart';
import '../../features/moments/pages/moments_page.dart';
import '../../features/moments/pages/create_moment_page.dart';
import '../../features/relationships/pages/health_page.dart';
import '../../features/relationships/pages/calendar_page.dart';
import '../../features/settings/pages/settings_page.dart';
import '../../features/settings/pages/edit_profile_page.dart';
import '../../features/friends/pages/add_friend_page.dart';
import '../../features/friends/pages/friend_requests_page.dart';
import '../../features/friends/pages/friends_list_page.dart';
import '../../features/group/pages/create_group_page.dart';
import '../../features/group/pages/group_settings_page.dart';
import '../../features/group/pages/add_group_members_page.dart';
import '../state/auth_state.dart';

/// 路由配置
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  
  return GoRouter(
    initialLocation: '/welcome',
    debugLogDiagnostics: true,
    routes: [
      // 欢迎页
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomePage(),
      ),
      
      // 登录页
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      
      // 创建分身引导页
      GoRoute(
        path: '/create-agent',
        name: 'create-agent',
        builder: (context, state) => const CreateAgentPage(),
      ),
      
      // BYOK 配置列表页
      GoRoute(
        path: '/byok-config',
        name: 'byok-config',
        builder: (context, state) => const BYOKConfigListPage(),
      ),
      
      // 添加供应商页
      GoRoute(
        path: '/add-provider',
        name: 'add-provider',
        builder: (context, state) => const AddProviderPage(),
      ),
      
      // 配置成功页
      GoRoute(
        path: '/config-success',
        name: 'config-success',
        builder: (context, state) {
          final providerName = state.uri.queryParameters['provider'] ?? 'AI供应商';
          return ConfigSuccessPage(providerName: providerName);
        },
      ),
      
      // 主导航（需要登录）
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
            routes: [
              GoRoute(
                path: 'calendar',
                name: 'calendar',
                builder: (context, state) => const CalendarPage(),
              ),
            ],
          ),
          GoRoute(
            path: '/moments',
            name: 'moments',
            builder: (context, state) => const MomentsPage(),
            routes: [
              GoRoute(
                path: 'create',
                name: 'create-moment',
                builder: (context, state) => const CreateMomentPage(),
              ),
            ],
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
      
                // 编辑资料页
                GoRoute(
                  path: '/profile/edit',
                  name: 'edit-profile',
                  builder: (context, state) => const EditProfilePage(),
                ),
                ],
      ),
      
      // 分身编辑页
      GoRoute(
        path: '/agents/:id',
        name: 'agent-edit',
        builder: (context, state) => AgentEditPage(agentId: state.pathParameters['id']!),
      ),
      
      // 聊天详情页
      GoRoute(
        path: '/chat/:id',
        name: 'chat',
        builder: (context, state) => ChatPage(conversationId: state.pathParameters['id']!),
      ),
      
      // 待确认消息页面
      GoRoute(
        path: '/pending-confirmations/:conversationId',
        name: 'pending-confirmations',
        builder: (context, state) => PendingConfirmationPage(
          conversationId: state.pathParameters['conversationId']!,
        ),
      ),
      
      // 创建群聊
            GoRoute(
              path: '/group/create',
              name: 'create-group',
              builder: (context, state) => const CreateGroupPage(),
            ),
      
            // 群聊设置
                  GoRoute(
                    path: '/group/:id/settings',
                    name: 'group-settings',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final name = state.uri.queryParameters['name'] ?? '';
                      final isOwner = state.uri.queryParameters['isOwner'] == 'true';
                      return GroupSettingsPage(
                        conversationId: id,
                        groupName: name,
                        isOwner: isOwner,
                      );
                    },
                  ),
      
                  // 添加群成员
                  GoRoute(
                    path: '/group/:id/members/add',
                    name: 'add-group-members',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return AddGroupMembersPage(conversationId: id);
                    },
                  ),
      
      // 好友相关路由
      GoRoute(
        path: '/friends',
        name: 'friends',
        builder: (context, state) => const FriendsListPage(),
      ),
      GoRoute(
        path: '/friends/add',
        name: 'add-friend',
        builder: (context, state) => const AddFriendPage(),
      ),
      GoRoute(
        path: '/friends/requests',
        name: 'friend-requests',
        builder: (context, state) => const FriendRequestsPage(),
      ),
    ],
    
    // 重定向逻辑
        redirect: (context, state) {
          // 如果是初始状态或加载中，不执行重定向
          if (authState is AuthInitial || authState is AuthLoading) {
            print('⏳ 认证状态加载中，暂不重定向');
            return null;
          }
      
          final isAuthenticated = authState is AuthAuthenticated;
          final hasCompletedOnboarding = authState is AuthAuthenticated 
              ? authState.hasCompletedOnboarding 
              : false;
      
          final currentPath = state.matchedLocation;
          print('🔄 路由重定向检测: path=$currentPath, authenticated=$isAuthenticated, onboarding=$hasCompletedOnboarding');
      
          final isOnWelcome = currentPath == '/welcome';
          final isOnLogin = currentPath == '/login';
          final isOnCreateAgent = currentPath == '/create-agent';
          final isOnByok = currentPath == '/byok-config';
          final isOnAddProvider = currentPath == '/add-provider';
          final isOnConfigSuccess = currentPath == '/config-success';
      
          // 未登录时，重定向到欢迎页
          if (!isAuthenticated && !isOnWelcome && !isOnLogin) {
            print('↩️ 未登录，重定向到 /welcome');
            return '/welcome';
          }
      
          // 已登录但未完成引导，允许访问引导相关页面
          if (isAuthenticated && !hasCompletedOnboarding &&
              !isOnCreateAgent && !isOnByok && !isOnAddProvider && !isOnConfigSuccess) {
            print('↩️ 已登录未完成引导，重定向到 /create-agent');
            return '/create-agent';
          }
      
          // 已登录且已完成引导，允许访问创建分身相关页面
          if (isAuthenticated && hasCompletedOnboarding &&
              (isOnWelcome || isOnLogin)) {
            print('↩️ 已登录已完成引导，重定向到 /home');
            return '/home';
          }
      
          // 未登录用户在引导页面，重定向到欢迎页
          if (!isAuthenticated && (isOnCreateAgent || isOnByok || isOnAddProvider || isOnConfigSuccess)) {
            print('↩️ 未登录用户在引导页，重定向到 /welcome');
            return '/welcome';
          }
      
          print('✅ 无需重定向');
          return null;
        },
    
    // 错误处理
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('页面不存在: ${state.error}'),
      ),
    ),
  );
});

/// 主导航容器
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
  
  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    
    int currentIndex = 0;
    if (location == '/home') currentIndex = 0;
    if (location == '/relationships') currentIndex = 1;
    if (location == '/moments') currentIndex = 2;
    if (location == '/agents') currentIndex = 3;
    if (location == '/settings') currentIndex = 4;
    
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
          icon: Icon(Icons.explore_outlined),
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
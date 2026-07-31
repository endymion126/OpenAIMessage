import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:media_kit/media_kit.dart'; // 视频播放器
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/router/app_router.dart';
import 'core/providers/websocket_provider.dart';
import 'core/services/hosting_engine.dart';
import 'core/services/notification_service.dart';
import 'core/network/websocket_dispatcher.dart';
import 'core/state/conversation_state.dart';
import 'features/friends/providers/friend_provider.dart';
import 'shared/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 初始化 media_kit
  MediaKit.ensureInitialized();
  
  // 加载环境变量
  await dotenv.load(fileName: '.env');
  
  // 初始化通知服务
  await NotificationService().initialize();
  await NotificationService().requestPermission();
  
  // 初始化 WebSocket Dispatcher
  WebSocketDispatcher.instance.start();
  
  runApp(const ProviderScope(child: AIMessageApp()));
}

class AIMessageApp extends ConsumerStatefulWidget {
  const AIMessageApp({super.key});

  @override
  ConsumerState<AIMessageApp> createState() => _AIMessageAppState();
}

class _AIMessageAppState extends ConsumerState<AIMessageApp> {
  final _lifecycleObserver = AppLifecycleObserver();
  
  @override
  void initState() {
    super.initState();
    
    // 添加生命周期监听
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
    
    // 设置通知点击回调
    NavigationHelper.setNavigator((conversationId) {
      // 跳转到聊天页面
      final router = ref.read(routerProvider);
      router.push('/chat/$conversationId');
    });
    
    // 设置好友请求通知点击回调
    NavigationHelper.setFriendRequestsNavigator(() {
      final router = ref.read(routerProvider);
      router.push('/friends/requests');
    });
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    
    // 初始化 WebSocket 连接（自动监听认证状态）
    ref.watch(wsConnectionProvider);
    
    // 初始化好友 Provider（监听好友请求）
    ref.watch(friendProvider);
    
    // 初始化会话列表 Provider（监听新消息）
    ref.watch(conversationListProvider);

    // 启动托管引擎（监听消息并自动触发 AI 回复）
    final hostingEngine = ref.watch(hostingEngineProvider);
    hostingEngine.start();

    return MaterialApp.router(
      title: 'AIMessage',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      locale: const Locale('zh', 'CN'),
    );
  }
}
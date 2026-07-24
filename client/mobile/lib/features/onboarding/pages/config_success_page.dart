import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/agent_creation_state.dart';
import '../../../core/state/auth_state.dart';

/// 配置成功页面
class ConfigSuccessPage extends ConsumerStatefulWidget {
  final String providerName;
  
  const ConfigSuccessPage({
    super.key,
    required this.providerName,
  });

  @override
  ConsumerState<ConfigSuccessPage> createState() => _ConfigSuccessPageState();
}

class _ConfigSuccessPageState extends ConsumerState<ConfigSuccessPage> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  bool _isCreatingAgent = false;

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeIn,
      ),
    );
    
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );
    
    _controller.forward();
  }
  
  Future<void> _createAgent() async {
    if (_isCreatingAgent) return;
    
    setState(() => _isCreatingAgent = true);
    
    try {
      final agentState = ref.read(agentCreationProvider);
      
      if (agentState == null) {
        print('⚠️ 没有找到分身创建状态，跳过创建');
        return;
      }
      
      // 构建persona_prompt
      final personaPrompt = _buildPersonaPrompt(agentState);
      
      // 调用后端API创建agent
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.post(
        '/v1/agents',
        data: {
          'name': agentState.name,
          'persona_prompt': personaPrompt,
          'style': {
            'tone': agentState.tone,
            'template': agentState.templateId,
          },
        },
      );
      
      print('✅ Agent创建成功: ${response.data}');
      
      // 清除创建状态
      ref.read(agentCreationProvider.notifier).state = null;
      
      // 标记用户已完成onboarding
      final authState = ref.read(authStateProvider);
      if (authState is AuthAuthenticated) {
        // 使用 copyWith 更新状态，避免直接访问 notifier.state
        final updatedState = authState.copyWith(
          hasCompletedOnboarding: true,
        );
        ref.read(authStateProvider.notifier).state = updatedState;
      }
    } catch (e) {
      print('❌ 创建Agent失败: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('创建分身失败: $e')),
        );
      }
    } finally {
      setState(() => _isCreatingAgent = false);
    }
  }
  
  String _buildPersonaPrompt(AgentCreationState state) {
    final buffer = StringBuffer();
    
    buffer.writeln('我是${state.name}。');
    
    // 根据模板添加人设描述
    switch (state.templateId) {
      case 'life':
        buffer.writeln('我是一个生活分身，擅长陪朋友闲聊日常，轻松幽默，接得住梗。');
        break;
      case 'business':
        buffer.writeln('我是一个商务分身，稳重得体，擅长跟进客户、约会议、不漏商机。');
        break;
      case 'interest':
        buffer.writeln('我是一个兴趣分身，热爱在同好群里聊摄影、聊球、聊一切热爱。');
        break;
      case 'custom':
        if (state.description != null) {
          buffer.writeln(state.description!);
        }
        break;
    }
    
    // 添加语气风格
    buffer.writeln('我的说话风格是${state.tone}。');
    
    return buffer.toString();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 成功图标动画
              ScaleTransition(
                scale: _scaleAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 80,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // 成功文本
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    const Text(
                      '配置成功！',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2016),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    Text(
                      '${widget.providerName} 已成功配置',
                      style: TextStyle(
                        fontSize: 16,
                        color: const Color(0xFF2D2016).withOpacity(0.7),
                      ),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    Text(
                      '您的AI分身已经可以开始工作了',
                      style: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF2D2016).withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 60),
              
              // 按钮组
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    // 进入聊天列表按钮
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () async {
                          // 创建agent
                          await _createAgent();
                          
                          // 跳转到聊天列表
                          context.go('/home');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE88B6B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          '开始聊天',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // 继续配置按钮
                    TextButton(
                      onPressed: () => context.go('/byok-config'),
                      child: const Text(
                        '继续配置其他供应商',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFFD4944A),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
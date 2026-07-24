import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/state/agent_creation_state.dart';

/// BYOK配置列表页 - 显示已配置的AI供应商
class BYOKConfigListPage extends ConsumerStatefulWidget {
  const BYOKConfigListPage({super.key});

  @override
  ConsumerState<BYOKConfigListPage> createState() => _BYOKConfigListPageState();
}

class _BYOKConfigListPageState extends ConsumerState<BYOKConfigListPage> {
  List<Map<String, dynamic>> _configs = [];
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadConfigs();
  }
  
  Future<void> _loadConfigs() async {
    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.get('/v1/users/me/ai-configs');
      
      print('📋 加载配置响应: ${response.data}');
      
      if (response.data['data'] != null) {
        final configs = List<Map<String, dynamic>>.from(response.data['data']);
        print('📋 配置数量: ${configs.length}');
        
        setState(() {
          _configs = configs;
          _isLoading = false;
        });
      } else {
        print('⚠️ 响应数据为空');
        setState(() {
          _configs = [];
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ 加载配置失败: $e');
      setState(() {
        _configs = [];
        _isLoading = false;
      });
    }
  }
  
  String _maskApiKey(String key) {
    if (key.length <= 8) return '****';
    return '${key.substring(0, 4)}****${key.substring(key.length - 4)}';
  }
  
  String _getProviderName(String providerId) {
    const providerNames = {
      'zhipu': '智谱AI',
      'bailian': '阿里百炼',
      'volcengine': '火山云',
    };
    return providerNames[providerId] ?? providerId;
  }
  
  String _getProviderAbbr(String providerId) {
    const abbrs = {
      'zhipu': '智',
      'bailian': '百',
      'volcengine': '火',
    };
    return abbrs[providerId] ?? 'AI';
  }
  
  Color _getProviderColor(String providerId) {
    const colors = {
      'zhipu': Color(0xFF2D7DFF),
      'bailian': Color(0xFFFF6A00),
      'volcengine': Color(0xFFE84026),
    };
    return colors[providerId] ?? const Color(0xFF6B7280);
  }
  
  Future<void> _deleteConfig(String providerId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除配置'),
        content: Text('确定要删除 ${_getProviderName(providerId)} 的配置吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      try {
        final apiClient = ref.read(apiClientProvider);
        await apiClient.delete('/v1/users/me/ai-configs/$providerId');
        
        _loadConfigs();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('删除失败: $e')),
          );
        }
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      appBar: AppBar(
        title: const Text('AI模型配置'),
        backgroundColor: const Color(0xFFFDF8F3),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2D2016)),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: Column(
        children: [
          // 配置列表
          Expanded(
            child: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : _configs.isEmpty 
                    ? const Center(child: Text('暂无配置'))
                    : _buildConfigList(),
          ),
          
          // 底部按钮
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // 添加供应商按钮
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await context.push('/add-provider');
                      _loadConfigs(); // 返回后刷新
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('添加供应商'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE88B6B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                
                // 完成按钮
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      // 获取分身创建状态
                      final agentState = ref.read(agentCreationProvider);
                      
                      if (agentState != null) {
                        try {
                          // 调用API创建分身
                          final dio = ref.read(apiClientProvider);
                          final response = await dio.post('/v1/agents', data: {
                            'name': agentState.name,
                            'persona_prompt': _buildPersonaPrompt(agentState),
                            'style': {
                              'tone': agentState.tone,
                              'template': agentState.templateId,
                            },
                          });
                          
                          print('✅ 分身创建成功: ${response.data}');
                        } catch (e) {
                          print('❌ 创建分身失败: $e');
                        }
                      }
                      
                      // 标记用户已完成onboarding
                      final authState = ref.read(authStateProvider);
                      if (authState is AuthAuthenticated) {
                        final updatedState = authState.copyWith(
                          hasCompletedOnboarding: true,
                        );
                        ref.read(authStateProvider.notifier).state = updatedState;
                      }
                      
                      // 跳转到首页
                      context.go('/home');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D2016),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Text(
                      '完成',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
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
  
  Widget _buildConfigList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _configs.length,
      itemBuilder: (context, index) {
        final config = _configs[index];
        return _buildConfigCard(config);
      },
    );
  }
  
  Widget _buildConfigCard(Map<String, dynamic> config) {
    final providerId = config['provider_id'] as String;
    final baseUrl = config['base_url'] as String;
    final chatModel = config['chat_model'] as String? ?? '未设置';
    final visionModel = config['vision_model'] as String?;
    final summaryModel = config['summary_model'] as String?;
    
    // TODO: 从本地存储读取API Key
    final apiKey = '«redacted:sk-…»';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 头部：供应商信息
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getProviderColor(providerId).withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                // 供应商图标
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _getProviderColor(providerId),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _getProviderAbbr(providerId),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // 供应商名称和状态
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getProviderName(providerId),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D2016),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '已配置',
                        style: TextStyle(
                          fontSize: 12,
                          color: const Color(0xFF2D2016).withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                // 删除按钮
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  color: Colors.red.withOpacity(0.7),
                  onPressed: () => _deleteConfig(providerId),
                ),
              ],
            ),
          ),
          
          // 内容：配置详情
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Base URL
                _buildDetailRow('Endpoint', baseUrl),
                const SizedBox(height: 12),
                
                // API Key
                _buildDetailRow('API Key', _maskApiKey(apiKey)),
                const SizedBox(height: 12),
                
                const Divider(height: 24),
                
                // 模型配置
                const Text(
                  '模型配置',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2016),
                  ),
                ),
                const SizedBox(height: 12),
                
                _buildModelRow('对话模型', chatModel),
                if (visionModel != null && visionModel.isNotEmpty)
                  _buildModelRow('视觉模型', visionModel),
                if (summaryModel != null && summaryModel.isNotEmpty)
                  _buildModelRow('摘要模型', summaryModel),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF2D2016).withOpacity(0.6),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF2D2016),
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildModelRow(String label, String model) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            Icons.smart_toy,
            size: 16,
            color: const Color(0xFFD4944A),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 13,
              color: const Color(0xFF2D2016).withOpacity(0.6),
            ),
          ),
          Text(
            model,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2D2016),
            ),
          ),
        ],
      ),
    );
  }
  
  /// 根据分身创建状态生成人设提示词
  String _buildPersonaPrompt(AgentCreationState state) {
    final templatePrompts = {
      'life': '你是一个生活分身，擅长陪朋友闲聊日常，风格轻松幽默，能接得住梗。',
      'business': '你是一个商务分身，风格稳重得体，擅长跟进客户、约会议、把握商机。',
      'interest': '你是一个兴趣分身，热衷于在同好群里聊摄影、聊球、聊一切热爱的事物。',
      'custom': '',
    };
    
    final toneDescriptions = {
      '松弛幽默': '语气松弛幽默，像老朋友聊天一样自然。',
      '温柔体贴': '语气温柔体贴，关心对方的感受。',
      '简洁干练': '回复简洁干练，不拖泥带水。',
      '毒舌损友': '语气像损友一样，带点调侃但不会真正冒犯。',
      '正式礼貌': '语气正式礼貌，适合商务场合。',
    };
    
    final parts = <String>[];
    
    // 模板基础
    final basePrompt = templatePrompts[state.templateId] ?? '';
    if (basePrompt.isNotEmpty) {
      parts.add(basePrompt);
    }
    
    // 语气风格
    final toneDesc = toneDescriptions[state.tone] ?? '';
    if (toneDesc.isNotEmpty) {
      parts.add(toneDesc);
    }
    
    // 用户补充
    if (state.description != null && state.description!.isNotEmpty) {
      parts.add('关于用户：${state.description}');
    }
    
    return parts.join('\n\n');
  }
}
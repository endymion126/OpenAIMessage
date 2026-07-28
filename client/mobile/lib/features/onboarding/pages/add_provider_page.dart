import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/api_key_service.dart';

/// 添加AI供应商配置页面
class AddProviderPage extends ConsumerStatefulWidget {
  const AddProviderPage({super.key});

  @override
  ConsumerState<AddProviderPage> createState() => _AddProviderPageState();
}

class _AddProviderPageState extends ConsumerState<AddProviderPage> {
  int _selectedProvider = 0;
  int _selectedEndpoint = 0;
  final _apiKeyController = TextEditingController();
  final _customBaseUrlController = TextEditingController();
  bool _isVerifying = false;
  bool _isVerified = false;
  bool _useCustomUrl = false;
  
  String _chatModel = '';
  String _visionModel = '';
  String _summaryModel = '';
  
  final List<Map<String, dynamic>> _providers = [
    {
      'id': 'zhipu',
      'abbr': '智',
      'name': '智谱AI',
      'desc': 'GLM系列 · 性价比高',
      'color': const Color(0xFF1E40AF),
      'api_format': 'openai',
      'fixed_url': 'https://open.bigmodel.cn/api/paas/v4',
      'endpoints': [],
      'models': [
        {'id': 'GLM-4.7-Flash', 'name': 'GLM-4.7-Flash', 'desc': '性价比最高', 'type': 'chat'},
        {'id': 'GLM-4-Flash', 'name': 'GLM-4-Flash', 'desc': '快速响应', 'type': 'chat'},
        {'id': 'GLM-4', 'name': 'GLM-4', 'desc': '标准模型', 'type': 'chat'},
        {'id': 'GLM-4-Plus', 'name': 'GLM-4-Plus', 'desc': '高级模型', 'type': 'chat'},
        {'id': 'GLM-4-Long', 'name': 'GLM-4-Long', 'desc': '长上下文', 'type': 'chat'},
        {'id': 'GLM-4V', 'name': 'GLM-4V', 'desc': '视觉模型', 'type': 'vision'},
      ],
    },
    {
      'id': 'bailian',
      'abbr': '百',
      'name': '阿里百炼',
      'desc': '通义千问 · 多节点',
      'color': const Color(0xFFFF6A00),
      'api_format': 'openai',
      'endpoints': [
        {'name': '标准版', 'url': 'https://dashscope.aliyuncs.com/compatible-mode/v1'},
        {'name': '北京节点', 'url': 'https://dashscope.cn-beijing.aliyuncs.com/compatible-mode/v1'},
        {'name': '上海节点', 'url': 'https://dashscope.cn-shanghai.aliyuncs.com/compatible-mode/v1'},
        {'name': '深圳节点', 'url': 'https://dashscope.cn-shenzhen.aliyuncs.com/compatible-mode/v1'},
      ],
      'models': [
        {'id': 'qwen-turbo', 'name': 'qwen-turbo', 'desc': '快速模型', 'type': 'chat'},
        {'id': 'qwen-plus', 'name': 'qwen-plus', 'desc': '标准模型', 'type': 'chat'},
        {'id': 'qwen-max', 'name': 'qwen-max', 'desc': '高级模型', 'type': 'chat'},
        {'id': 'qwen-max-longcontext', 'name': 'qwen-max-longcontext', 'desc': '长上下文', 'type': 'chat'},
        {'id': 'qwen-vl-plus', 'name': 'qwen-vl-plus', 'desc': '视觉模型', 'type': 'vision'},
        {'id': 'qwen-vl-max', 'name': 'qwen-vl-max', 'desc': '高级视觉', 'type': 'vision'},
      ],
    },
    {
      'id': 'volcengine',
      'abbr': '火',
      'name': '火山云',
      'desc': '豆包系列 · 多区域',
      'color': const Color(0xFFE53935),
      'api_format': 'openai',
      'endpoints': [
        {'name': '华北', 'url': 'https://ark.cn-beijing.volces.com/api/v3'},
        {'name': '华东', 'url': 'https://ark.cn-shanghai.volces.com/api/v3'},
        {'name': '华南', 'url': 'https://ark.cn-guangzhou.volces.com/api/v3'},
      ],
      'models': [
        {'id': 'doubao-pro-4k', 'name': 'doubao-pro-4k', 'desc': '标准模型', 'type': 'chat'},
        {'id': 'doubao-pro-32k', 'name': 'doubao-pro-32k', 'desc': '中等上下文', 'type': 'chat'},
        {'id': 'doubao-pro-128k', 'name': 'doubao-pro-128k', 'desc': '长上下文', 'type': 'chat'},
        {'id': 'doubao-vision-pro', 'name': 'doubao-vision-pro', 'desc': '视觉模型', 'type': 'vision'},
      ],
    },
  ];
  
  @override
  void initState() {
    super.initState();
    _initDefaultModels();
  }
  
  void _initDefaultModels() {
    final provider = _providers[_selectedProvider];
    final models = provider['models'] as List;
    
    final chatModel = models.cast<Map<String, dynamic>>().firstWhere(
      (m) => m['type'] == 'chat',
      orElse: () => models[0] as Map<String, dynamic>,
    );
    final visionModel = models.cast<Map<String, dynamic>>().firstWhere(
      (m) => m['type'] == 'vision',
      orElse: () => models[0] as Map<String, dynamic>,
    );
    
    _chatModel = chatModel['id'] as String;
    _visionModel = visionModel['id'] as String;
    _summaryModel = _chatModel;
  }
  
  @override
  void dispose() {
    _apiKeyController.dispose();
    _customBaseUrlController.dispose();
    super.dispose();
  }
  
  String get _currentBaseUrl {
    final provider = _providers[_selectedProvider];
    
    if (provider['fixed_url'] != null) {
      return provider['fixed_url'] as String;
    }
    
    if (_useCustomUrl && _customBaseUrlController.text.isNotEmpty) {
      return _customBaseUrlController.text;
    }
    
    final endpoints = provider['endpoints'] as List;
    if (endpoints.isNotEmpty && _selectedEndpoint < endpoints.length) {
      return endpoints[_selectedEndpoint]['url'] as String;
    }
    
    return '';
  }
  
  Future<void> _verifyApiKey() async {
    if (_apiKeyController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入API Key')),
      );
      return;
    }
    
    final baseUrl = _currentBaseUrl;
    if (baseUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择或输入Base URL')),
      );
      return;
    }
    
    setState(() => _isVerifying = true);
    
    try {
      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/models',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${_apiKeyController.text}',
          },
        ),
      );
      
      if (response.statusCode == 200) {
        setState(() => _isVerified = true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('API Key验证成功')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('验证失败: $e')),
        );
      }
    } finally {
      setState(() => _isVerifying = false);
    }
  }
  
  Future<void> _saveConfig() async {
    if (!_isVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先验证API Key')),
      );
      return;
    }

    try {
      final providerId = _providers[_selectedProvider]['id'] as String;
      final apiClient = ref.read(apiClientProvider);
      await apiClient.post(
        '/v1/users/me/ai-configs',
        data: {
          'provider_id': providerId,
          'base_url': _currentBaseUrl,
          'chat_model': _chatModel,
          'vision_model': _visionModel,
          'summary_model': _summaryModel,
        },
      );

      // 保存 API Key 到本地安全存储
      await ref.read(apiKeyServiceProvider).saveApiKey(
        providerId,
        _apiKeyController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('配置保存成功')),
        );
        // 跳回配置列表页
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      appBar: AppBar(
        title: const Text('添加AI供应商'),
        backgroundColor: const Color(0xFFFDF8F3),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2D2016)),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 供应商选择
            _buildProviderSelection(),
            const SizedBox(height: 24),
            
            // Base URL配置
            if (_providers[_selectedProvider]['endpoints'] != null &&
                (_providers[_selectedProvider]['endpoints'] as List).isNotEmpty)
              _buildEndpointSelection(),
            
            if (_providers[_selectedProvider]['fixed_url'] == null)
              _buildCustomUrlToggle(),
            
            const SizedBox(height: 24),
            
            // API Key输入
            _buildApiKeyInput(),
            const SizedBox(height: 24),
            
            // 模型分配
            _buildModelAssignment(),
            const SizedBox(height: 32),
            
            // 保存按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isVerified ? _saveConfig : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE88B6B),
                  disabledBackgroundColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _isVerified ? '保存配置' : '请先验证API Key',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _isVerified ? Colors.white : Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProviderSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '选择AI供应商',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2016),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: _providers.asMap().entries.map((entry) {
            final index = entry.key;
            final provider = entry.value;
            
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedProvider = index;
                    _selectedEndpoint = 0;
                    _isVerified = false;
                    _apiKeyController.clear();
                    _initDefaultModels();
                  });
                },
                child: Container(
                  margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _selectedProvider == index
                        ? (provider['color'] as Color).withOpacity(0.1)
                        : Colors.white,
                    border: Border.all(
                      color: _selectedProvider == index
                          ? provider['color'] as Color
                          : Colors.grey.shade300,
                      width: _selectedProvider == index ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: provider['color'] as Color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          provider['abbr'] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        provider['name'] as String,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _selectedProvider == index
                              ? provider['color'] as Color
                              : const Color(0xFF2D2016),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  
  Widget _buildEndpointSelection() {
    final provider = _providers[_selectedProvider];
    final endpoints = provider['endpoints'] as List;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '选择节点',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2016),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: endpoints.asMap().entries.map((entry) {
            final index = entry.key;
            final endpoint = entry.value;
            
            return GestureDetector(
              onTap: () => setState(() => _selectedEndpoint = index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedEndpoint == index
                      ? const Color(0xFFE88B6B)
                      : Colors.white,
                  border: Border.all(
                    color: _selectedEndpoint == index
                        ? const Color(0xFFE88B6B)
                        : Colors.grey.shade300,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  endpoint['name'] as String,
                  style: TextStyle(
                    fontSize: 13,
                    color: _selectedEndpoint == index
                        ? Colors.white
                        : const Color(0xFF2D2016),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  
  Widget _buildCustomUrlToggle() {
    return Column(
      children: [
        Row(
          children: [
            Checkbox(
              value: _useCustomUrl,
              onChanged: (value) => setState(() => _useCustomUrl = value ?? false),
              activeColor: const Color(0xFFE88B6B),
            ),
            const Text('使用自定义URL'),
          ],
        ),
        if (_useCustomUrl)
          TextField(
            controller: _customBaseUrlController,
            decoration: const InputDecoration(
              labelText: 'Base URL',
              hintText: 'https://api.example.com/v1',
              border: OutlineInputBorder(),
            ),
          ),
      ],
    );
  }
  
  Widget _buildApiKeyInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'API Key',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2016),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _apiKeyController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: '输入API Key',
            suffixIcon: IconButton(
              icon: const Icon(Icons.visibility),
              onPressed: () {
                setState(() {
                  // Toggle visibility
                });
              },
            ),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isVerifying ? null : _verifyApiKey,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isVerified
                  ? Colors.green
                  : const Color(0xFFD4944A),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isVerifying
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _isVerified ? '验证成功' : '验证API Key',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildModelAssignment() {
    final provider = _providers[_selectedProvider];
    final models = provider['models'] as List;
    
    final chatModels = models.where((m) => m['type'] == 'chat').toList();
    final visionModels = models.where((m) => m['type'] == 'vision').toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '模型配置',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2016),
          ),
        ),
        const SizedBox(height: 12),
        
        // 对话模型
        _buildModelDropdown('对话模型', chatModels, _chatModel, (value) {
          setState(() => _chatModel = value);
        }),
        const SizedBox(height: 12),
        
        // 视觉模型
        if (visionModels.isNotEmpty)
          _buildModelDropdown('视觉模型', visionModels, _visionModel, (value) {
            setState(() => _visionModel = value);
          }),
        const SizedBox(height: 12),
        
        // 摘要模型
        _buildModelDropdown('摘要模型', chatModels, _summaryModel, (value) {
          setState(() => _summaryModel = value);
        }),
      ],
    );
  }
  
  Widget _buildModelDropdown(
    String label,
    List models,
    String value,
    Function(String) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: models.map<DropdownMenuItem<String>>((model) {
        return DropdownMenuItem<String>(
          value: model['id'] as String,
          child: Text('${model['name']} - ${model['desc']}'),
        );
      }).toList(),
      onChanged: (val) => onChanged(val!),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/components.dart';
import '../../../core/network/api_client.dart';

/// 分身编辑页
/// 
/// 设计稿：11-agent-edit.html
class AgentEditPage extends ConsumerStatefulWidget {
  final String agentId;
  
  const AgentEditPage({super.key, required this.agentId});

  @override
  ConsumerState<AgentEditPage> createState() => _AgentEditPageState();
}

class _AgentEditPageState extends ConsumerState<AgentEditPage> {
  Map<String, dynamic>? _agent;
  bool _isLoading = true;
  String? _error;
  
  int _currentTab = 0;
  final TextEditingController _promptController = TextEditingController();
  
  // 供应商选择
  List<Map<String, dynamic>> _providers = [];
  String? _selectedProviderId;
  bool _isLoadingProviders = false;

  @override
  void initState() {
    super.initState();
    _loadAgent();
    _loadProviders();
  }

  Future<void> _loadProviders() async {
      setState(() => _isLoadingProviders = true);
      try {
        final dio = ref.read(apiClientProvider);
        // 使用正确的API获取用户AI配置
        final response = await dio.get('/v1/users/me/ai-configs');
        final data = response.data as Map<String, dynamic>?;
        if (data != null && data['data'] != null) {
          final configs = List<Map<String, dynamic>>.from(data['data']);
          print('📦 加载AI配置成功: ${configs.length}个');
          for (final c in configs) {
            print('  - ${c['provider_id']}: ${c['chat_model']}');
          }
          setState(() {
            _providers = configs;
            _isLoadingProviders = false;
          });
        } else {
          print('⚠️ AI配置数据为空');
          setState(() => _isLoadingProviders = false);
        }
      } catch (e) {
        print('❌ 加载AI配置失败: $e');
        setState(() => _isLoadingProviders = false);
      }
    }

  Future<void> _loadAgent() async {
    try {
      final dio = ref.read(apiClientProvider);
      final response = await dio.get('/v1/agents/${widget.agentId}');
      final data = response.data as Map<String, dynamic>?;
      if (data != null && data['id'] != null) {
        setState(() {
          _agent = data;
          _promptController.text = data['persona_prompt'] as String? ?? '';
          _selectedProviderId = data['default_provider_id'] as String?;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.warmInk),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          '分身编辑',
          style: TextStyle(color: AppColors.warmInk),
        ),
        backgroundColor: AppColors.paper,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: AppColors.warmInk),
            onSelected: (value) {
              if (value == 'delete') {
                _deleteAgent();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: AppColors.cinnabar),
                    SizedBox(width: 8),
                    Text('删除分身', style: TextStyle(color: AppColors.cinnabar)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(),
      bottomNavigationBar: _buildFooter(),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildProfile(),
          const SizedBox(height: 16),
          _buildTabs(),
          const SizedBox(height: 16),
          if (_currentTab == 0)
            _buildPromptSection()
          else if (_currentTab == 1)
            _buildMemorySection()
          else if (_currentTab == 2)
            _buildRulesSection()
          else if (_currentTab == 3)
            _buildDataSection(),
        ],
      ),
    );
  }

  Widget _buildProfile() {
    final name = _agent?['name'] as String? ?? '未命名分身';
    final createdAt = _agent?['created_at'] as String?;
    final status = _agent?['status'] as String? ?? 'inactive';
    final isActive = status == 'active';
    
    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: AppColors.persimmon,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  name[0],
                  style: const TextStyle(
                    fontFamily: 'NotoSerifSC',
                    fontSize: 30,
                    color: Color(0xFFFFF9F0),
                  ),
                ),
              ),
            ),
            // 状态指示器
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.pine : AppColors.ink3,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isActive ? '启用' : '暂停',
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          name,
          style: const TextStyle(
            fontFamily: 'NotoSerifSC',
            fontSize: 21,
            color: AppColors.warmInk,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '创建于 ${_formatDate(createdAt)} · 已代聊 1,284 条', // TODO: 从API获取
          style: const TextStyle(fontSize: 12, color: AppColors.ink2),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.paper2,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          _buildTab(0, '人设提示词'),
          _buildTab(1, '记忆'),
          _buildTab(2, '托管规则'),
          _buildTab(3, '模型商'),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label) {
    final isSelected = _currentTab == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.warmInk : null,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isSelected ? const Color(0xFFF7F2E9) : AppColors.ink2,
              fontWeight: isSelected ? FontWeight.w500 : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPromptSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'System Prompt',
                style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontSize: 14,
                  color: AppColors.warmInk,
                ),
              ),
              const Text(
                '专业模式',
                style: TextStyle(fontSize: 11, color: AppColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _promptController,
            maxLines: 7,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.75,
              color: AppColors.warmInk,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _buildVariableChip('变量：对方昵称'),
              _buildVariableChip('对方画像'),
              _buildVariableChip('近期共同经历'),
              _buildVariableChip('＋'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVariableChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.paper2,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, color: AppColors.ink2),
      ),
    );
  }

  Widget _buildMemorySection() {
    return Column(
      children: [
        Row(
          children: [
            const Text(
              '分身记住的事 · 27 条',
              style: TextStyle(
                fontFamily: 'NotoSerifSC',
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.warmInk,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {},
              child: const Text(
                '管理全部',
                style: TextStyle(fontSize: 11.5, color: AppColors.cinnabar),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        // TODO: 从API获取记忆列表
        _buildMemoryItem('关于我', '我不吃香菜，聚餐点菜时要避开', '来自 6.18 与周野的对话', AppColors.pineSoft, AppColors.pine),
        _buildMemoryItem('对方', '林小满对猫毛过敏，但很喜欢云吸猫', '来自 7.02 托管会话', const Color(0xFFFBEBDD), AppColors.persimmon),
        _buildMemoryItem('约定', '欠苏晚晴一本《置身事内》，见面时带给她', '来自 5.30 本人会话 · 12.31 过期', AppColors.goldSoft, AppColors.gold),
      ],
    );
  }

  Widget _buildMemoryItem(String kind, String content, String source, Color bgColor, Color textColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              kind,
              style: TextStyle(
                fontFamily: 'NotoSerifSC',
                fontSize: 10,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: AppColors.warmInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  source,
                  style: const TextStyle(fontSize: 10, color: AppColors.ink3),
                ),
              ],
            ),
          ),
          const Icon(Icons.delete_outline, size: 15, color: AppColors.ink3),
        ],
      ),
    );
  }

  /// 托管规则section - 占位
  Widget _buildRulesSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '托管规则',
            style: TextStyle(
              fontFamily: 'NotoSerifSC',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.warmInk,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '托管规则按联系人/群配置，支持分时段切换。',
            style: TextStyle(fontSize: 13, color: AppColors.ink2),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              // TODO: 跳转到托管规则配置页面
            },
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: const Text('配置托管规则'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.cinnabar,
              side: const BorderSide(color: AppColors.cinnabar),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 数据section - 供应商模型选择
  Widget _buildDataSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'AI 模型配置',
          style: TextStyle(
            fontFamily: 'NotoSerifSC',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.warmInk,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.smart_toy_outlined, size: 20, color: AppColors.cinnabar),
                  const SizedBox(width: 8),
                  const Text(
                    '默认供应商',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.warmInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_isLoadingProviders)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_providers.isEmpty)
                _buildEmptyProvider()
              else
                ..._providers.map((p) => _buildProviderItem(p)),
              if (_providers.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: GestureDetector(
                    onTap: () => context.push('/add-provider'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.paper2,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, size: 16, color: AppColors.cinnabar),
                          SizedBox(width: 4),
                          Text(
                            '添加新供应商',
                            style: TextStyle(fontSize: 12, color: AppColors.cinnabar),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyProvider() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.paper2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 32, color: AppColors.ink3),
          const SizedBox(height: 8),
          const Text(
            '暂无可用供应商',
            style: TextStyle(fontSize: 13, color: AppColors.ink2),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => context.push('/add-provider'),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('添加供应商'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cinnabar,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderItem(Map<String, dynamic> config) {
    final id = config['id'] as String? ?? '';
    final providerId = config['provider_id'] as String? ?? 'unknown';
    final chatModel = config['chat_model'] as String? ?? '';
    final isSelected = _selectedProviderId == id;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedProviderId = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.persimmon.withOpacity(0.1) : AppColors.paper2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.persimmon : AppColors.line,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getProviderColor(providerId),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                _getProviderAbbr(providerId),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getProviderName(providerId),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.warmInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chatModel.isNotEmpty ? chatModel : '未配置模型',
                    style: const TextStyle(fontSize: 11, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.persimmon, size: 20),
          ],
        ),
      ),
    );
  }

  String _getProviderName(String providerType) {
    const names = {
      'zhipu': '智谱AI',
      'bailian': '阿里百炼',
      'volcengine': '火山云',
      'openai': 'OpenAI',
      'anthropic': 'Anthropic',
      'deepseek': 'DeepSeek',
    };
    return names[providerType] ?? providerType;
  }

  String _getProviderAbbr(String providerType) {
    const abbrs = {
      'zhipu': '智',
      'bailian': '百',
      'volcengine': '火',
      'openai': 'O',
      'anthropic': 'A',
      'deepseek': 'D',
    };
    return abbrs[providerType] ?? 'AI';
  }

  Color _getProviderColor(String providerType) {
    const colors = {
      'zhipu': Color(0xFF2D7DFF),
      'bailian': Color(0xFFFF6A00),
      'volcengine': Color(0xFFE84026),
      'openai': Color(0xFF10A37F),
      'anthropic': Color(0xFFB57B4A),
      'deepseek': Color(0xFF0066FF),
    };
    return colors[providerType] ?? const Color(0xFF6B7280);
  }

  Widget _buildFooter() {
    final status = _agent?['status'] as String? ?? 'inactive';
    final isActive = status == 'active';
    
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () async {
                await _toggleAgentStatus(isActive);
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: isActive ? AppColors.cinnabar : AppColors.pine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isActive ? '暂停分身' : '启用分身',
                style: TextStyle(color: isActive ? AppColors.cinnabar : AppColors.pine),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: ElevatedButton(
              onPressed: () async {
                await _saveAgent();
                if (mounted) context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warmInk,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('保存'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAgentStatus(bool isActive) async {
    try {
      final dio = ref.read(apiClientProvider);
      await dio.patch(
        '/v1/agents/${widget.agentId}',
        data: {'status': isActive ? 'inactive' : 'active'},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isActive ? '分身已暂停' : '分身已启用')),
        );
        _loadAgent();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    }
  }

  Future<void> _deleteAgent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除分身'),
        content: const Text('确定要删除这个分身吗？删除后无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.cinnabar),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final dio = ref.read(apiClientProvider);
        await dio.delete('/v1/agents/${widget.agentId}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('分身已删除')),
          );
          context.go('/agents');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('删除失败: $e')),
          );
        }
      }
    }
  }

  Future<void> _saveAgent() async {
    try {
      final dio = ref.read(apiClientProvider);
      final data = <String, dynamic>{
        'persona_prompt': _promptController.text,
      };
      if (_selectedProviderId != null) {
        data['default_provider_id'] = _selectedProviderId;
      }
      await dio.patch(
        '/v1/agents/${widget.agentId}',
        data: data,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存成功')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.ink3),
          const SizedBox(height: 16),
          const Text('加载失败', style: TextStyle(fontSize: 16, color: AppColors.ink2)),
          const SizedBox(height: 8),
          Text(_error ?? '未知错误', style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadAgent,
            child: const Text('重试'),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '未知';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return '未知';
    }
  }
}
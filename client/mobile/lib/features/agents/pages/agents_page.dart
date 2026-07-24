import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/components.dart';
import '../../../core/network/api_client.dart';

/// 分身列表页
/// 
/// 设计稿：10-agents.html
class AgentsPage extends ConsumerStatefulWidget {
  const AgentsPage({super.key});

  @override
  ConsumerState<AgentsPage> createState() => _AgentsPageState();
}

class _AgentsPageState extends ConsumerState<AgentsPage> {
  List<Map<String, dynamic>> _agents = [];
  Map<String, Map<String, dynamic>> _aiConfigs = {}; // provider_id -> config
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final dio = ref.read(apiClientProvider);
      
      // 并行加载分身列表和AI配置
      final responses = await Future.wait([
        dio.get('/v1/agents'),
        dio.get('/v1/users/me/ai-configs'),
      ]);
      
      final agentsData = responses[0].data as Map<String, dynamic>?;
      final configsData = responses[1].data as Map<String, dynamic>?;
      
      final Map<String, Map<String, dynamic>> configsMap = {};
      if (configsData != null && configsData['data'] != null) {
        for (final config in configsData['data'] as List) {
          final c = config as Map<String, dynamic>;
          final id = c['id'] as String?;
          if (id != null) {
            configsMap[id] = c;
          }
        }
      }
      
      setState(() {
        _aiConfigs = configsMap;
        if (agentsData != null && agentsData['data'] != null) {
          _agents = List<Map<String, dynamic>>.from(agentsData['data']);
        } else {
          _agents = [];
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAgents() async => _loadData();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? _buildError()
                        : _buildAgentList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '我的分身',
                style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontWeight: FontWeight.w900,
                  fontSize: 27,
                  color: AppColors.warmInk,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${_agents.length} / 5 个分身 · Pro 不限量',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.ink2,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.persimmon.withOpacity(0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              '班',
              style: TextStyle(
                fontFamily: 'NotoSerifSC',
                fontSize: 12,
                color: AppColors.persimmon,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentList() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      children: [
        ..._agents.map((agent) => _buildAgentCard(agent)),
        _buildAddButton(),
        _buildProTip(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildAgentCard(Map<String, dynamic> agent) {
    final name = agent['name'] as String? ?? '未命名分身';
    final avatar = agent['avatar'] as String?;
    final status = agent['status'] as String? ?? 'inactive';
    final autonomy = agent['default_autonomy'] as String? ?? 'L1';
    final style = agent['style'] as Map<String, dynamic>?;
    final tone = style?['tone'] as String? ?? '松弛幽默';
    final defaultProviderId = agent['default_provider_id'] as String?;
    
    // 获取模型商信息
    String providerName = '未设置';
    String modelName = '';
    if (defaultProviderId != null && _aiConfigs.containsKey(defaultProviderId)) {
      final config = _aiConfigs[defaultProviderId]!;
      final providerId = config['provider_id'] as String? ?? '';
      providerName = _getProviderDisplayName(providerId);
      modelName = config['chat_model'] as String? ?? '';
    }
    
    // 统计数据（TODO: 从API获取）
    final todayChats = 0;
    final unwithdrawnRate = '—';
    
    // 托管状态
    final isWorking = status == 'active';
    final hostingCount = 0; // TODO: 从API获取
    
    return GestureDetector(
      onTap: () async {
        await context.push('/agents/${agent['id']}');
        // 返回后强制刷新列表
        _loadData();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // 状态标签
            Container(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: isWorking ? AppColors.amber : AppColors.ink3,
                      borderRadius: BorderRadius.circular(3.5),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isWorking 
                        ? (hostingCount > 0 ? '托管 $hostingCount 人' : '启用')
                        : '暂停',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isWorking ? AppColors.amber : AppColors.ink3,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 8),
            
            // 头像和名称
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _getAgentColor(avatar),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      name[0],
                      style: const TextStyle(
                        fontFamily: 'NotoSerifSC',
                        fontSize: 21,
                        color: Color(0xFFFFF9F0),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontFamily: 'NotoSerifSC',
                          fontSize: 16.5,
                          color: AppColors.warmInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$tone · $providerName',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 14),
            
            // 统计数据
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.line, style: BorderStyle.solid),
                ),
              ),
              child: Row(
                children: [
                  _buildStat('$todayChats', '今日代聊'),
                  _buildStat(unwithdrawnRate, '未被撤回'),
                  _buildStat(autonomy, '默认级别', isLast: true),
                ],
              ),
            ),
            
            // TODO: 托管范围
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String value, String label, {bool isLast = false}) {
    return Expanded(
      child: Container(
        decoration: isLast
            ? null
            : BoxDecoration(
                border: Border(
                  right: BorderSide(color: AppColors.line),
                ),
              ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: AppColors.warmInk,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.ink3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () => context.push('/create-agent'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.ink3, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '＋ 创建新分身 · 或从',
              style: TextStyle(fontSize: 14, color: AppColors.ink2),
            ),
            GestureDetector(
              onTap: () => context.push('/agent-market'),
              child: const Text(
                '分身市场',
                style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontSize: 14,
                  color: AppColors.cinnabar,
                ),
              ),
            ),
            const Text(
              '挑选达人同款',
              style: TextStyle(fontSize: 14, color: AppColors.ink2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProTip() {
    return const Text(
      '托管规则按联系人/群配置，支持分时段切换 · 了解多分身协作',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 11.5, color: AppColors.ink3),
    );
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
            onPressed: _loadAgents,
            child: const Text('重试'),
          ),
        ],
      ),
    );
  }

  Color _getAgentColor(String? avatar) {
    if (avatar == null) return AppColors.coral;
    
    // 根据avatar返回颜色
    switch (avatar.toLowerCase()) {
      case 'coral':
      case '闲':
        return AppColors.coral;
      case 'amber':
      case '程':
        return AppColors.amber;
      case 'gold':
      case '趣':
        return AppColors.gold;
      default:
        return AppColors.persimmon;
    }
  }
  
  /// 获取供应商显示名称
  String _getProviderDisplayName(String providerId) {
    const providerNames = {
      'deepseek': 'DeepSeek',
      'zhipu': '智谱AI',
      'openai': 'OpenAI',
      'anthropic': 'Anthropic',
      'google': 'Google',
      'moonshot': 'Moonshot',
      'baichuan': '百川',
      'qwen': '通义千问',
      'doubao': '豆包',
      'minimax': 'MiniMax',
      'yi': '零一万物',
      'baidu': '百度',
    };
    return providerNames[providerId.toLowerCase()] ?? providerId;
  }
}
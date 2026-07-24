import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/components.dart';
import '../../../core/state/agent_creation_state.dart';
import '../../../core/state/auth_state.dart';

/// 创建分身引导页
/// 
/// 对应原型：02-create-agent.html
/// 功能：
/// - 人设模板选择（生活/商务/兴趣/自定义）
/// - 分身名称输入
/// - 语气风格选择
/// - 人设补充（可选）
/// - 学习我的聊天风格开关
/// - 3步进度指示器
class CreateAgentPage extends ConsumerStatefulWidget {
  const CreateAgentPage({super.key});
  
  @override
  ConsumerState<CreateAgentPage> createState() => _CreateAgentPageState();
}

class _CreateAgentPageState extends ConsumerState<CreateAgentPage> {
  // 状态
  int _selectedTemplate = 0; // 默认选择"生活分身"
  final _nameController = TextEditingController(text: '小满 · 生活分身');
  final _descController = TextEditingController();
  int _selectedTone = 0; // 默认"松弛幽默"
  bool _learnFromHistory = false;
  
  // 模板数据
  final List<Map<String, dynamic>> _templates = [
    {
      'id': 'life',
      'emoji': '闲',
      'color': AppColors.persimmon,
      'name': '生活分身',
      'desc': '陪朋友闲聊日常，轻松幽默，接得住梗',
    },
    {
      'id': 'business',
      'emoji': '程',
      'color': AppColors.pine,
      'name': '商务分身',
      'desc': '稳重得体，跟进客户、约会议、不漏商机',
    },
    {
      'id': 'interest',
      'emoji': '趣',
      'color': AppColors.gold,
      'name': '兴趣分身',
      'desc': '在同好群里聊摄影、聊球、聊一切热爱',
    },
    {
      'id': 'custom',
      'emoji': '自',
      'color': AppColors.warmInk,
      'name': '自定义',
      'desc': '从零开始，写一段只属于你的人设',
    },
  ];
  
  // 语气风格
  final List<String> _tones = [
    '松弛幽默',
    '温柔体贴',
    '简洁干练',
    '毒舌损友',
    '正式礼貌',
  ];
  
  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // 进度指示器
          _buildProgressIndicator(),
          
          // 滚动内容
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  
                  // 问题标题
                  _buildQuestion(),
                  
                  const SizedBox(height: 6),
                  
                  // 提示
                  _buildHint(),
                  
                  const SizedBox(height: 22),
                  
                  // 模板选择
                  _buildTemplateGrid(),
                  
                  const SizedBox(height: 22),
                  
                  // 分身名称
                  _buildNameField(),
                  
                  const SizedBox(height: 22),
                  
                  // 语气风格
                  _buildToneSelector(),
                  
                  const SizedBox(height: 22),
                  
                  // 人设补充
                  _buildDescField(),
                  
                  const SizedBox(height: 20),
                  
                  // 学习开关
                  _buildLearnSwitch(),
                  
                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
          
          // 底部按钮
          _buildFooter(),
        ],
      ),
    );
  }
  
  /// AppBar
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.paper,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: AppColors.warmInk, size: 20),
        onPressed: () => context.go('/welcome'),
      ),
      title: const Text(
        '创建你的第一个分身',
        style: TextStyle(
          fontFamily: 'NotoSerifSC',
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.warmInk,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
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
          child: const Text(
            '跳过',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.ink2,
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
  
  /// 进度指示器（3步）
  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
      child: Row(
        children: List.generate(3, (index) {
          final isCompleted = index < 2; // 前两步已完成
          return Expanded(
            child: Container(
              height: 3,
              margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: isCompleted ? AppColors.cinnabar : AppColors.line,
              ),
            ),
          );
        }),
      ),
    );
  }
  
  /// 问题标题
  Widget _buildQuestion() {
    return const Text(
      '它替你在哪些场合\n出面？',
      style: TextStyle(
        fontFamily: 'NotoSerifSC',
        fontWeight: FontWeight.w900,
        fontSize: 26,
        height: 1.4,
        color: AppColors.warmInk,
      ),
    );
  }
  
  /// 提示
  Widget _buildHint() {
    return const Text(
      '人设与语气随时可改，之后还能添加更多分身。',
      style: TextStyle(
        fontSize: 13,
        color: AppColors.ink2,
      ),
    );
  }
  
  /// 模板选择网格
  Widget _buildTemplateGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.15,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _templates.length,
      itemBuilder: (context, index) {
        final template = _templates[index];
        final isSelected = _selectedTemplate == index;
        
        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedTemplate = index;
              
              // 自动更新名称
              if (index < 3) {
                _nameController.text = '${template['name'].toString().replaceAll('分身', '')}分身';
              } else {
                _nameController.text = '';
              }
            });
          },
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(
                color: isSelected ? AppColors.cinnabar : AppColors.line,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.cinnabar.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 表情图标
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: template['color'] as Color,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            template['emoji'] as String,
                            style: const TextStyle(
                              fontFamily: 'NotoSerifSC',
                              fontSize: 19,
                              color: Color(0xFFFFF9F0),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 10),
                      
                      // 名称
                      Text(
                        template['name'] as String,
                        style: const TextStyle(
                          fontFamily: 'NotoSerifSC',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warmInk,
                        ),
                      ),
                      
                      const SizedBox(height: 3),
                      
                      // 描述
                      Text(
                        template['desc'] as String,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.5,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 选中标记
                if (isSelected)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.cinnabar,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Center(
                        child: Text(
                          '选',
                          style: TextStyle(
                            fontFamily: 'NotoSerifSC',
                            fontSize: 10,
                            color: Color(0xFFFFF6EC),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  /// 分身名称输入
  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '分身的名字',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.ink2,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.warmInk,
          ),
          decoration: InputDecoration(
            hintText: '给分身起个名字',
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.line, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.line, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cinnabar, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          ),
        ),
      ],
    );
  }
  
  /// 语气风格选择
  Widget _buildToneSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '语气风格',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.ink2,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_tones.length, (index) {
            final isSelected = _selectedTone == index;
            
            return GestureDetector(
              onTap: () {
                setState(() => _selectedTone = index);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.warmInk : AppColors.paper2,
                  border: Border.all(
                    color: isSelected ? AppColors.warmInk : AppColors.line,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _tones[index],
                  style: TextStyle(
                    fontSize: 13,
                    color: isSelected ? const Color(0xFFF7F2E9) : AppColors.ink2,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
  
  /// 人设补充输入
  Widget _buildDescField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '人设补充（可选）',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.ink2,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _descController,
          maxLines: 2,
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.warmInk,
          ),
          decoration: InputDecoration(
            hintText: '例：我在杭州做产品设计，养了一只叫年糕的猫……',
            hintStyle: TextStyle(
              fontSize: 15,
              color: AppColors.ink3,
            ),
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.line, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.line, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cinnabar, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          ),
        ),
      ],
    );
  }
  
  /// 学习开关
  Widget _buildLearnSwitch() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.pineSoft,
        border: Border.all(color: const Color(0xFFB9CFC0), style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // 印章图标
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.pine,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Text(
                '学',
                style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFFFDF7),
                ),
              ),
            ),
          ),
          
          const SizedBox(width: 12),
          
          // 文字
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '学习我的聊天风格',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2E5A4C),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '授权后，分身会参考你的历史消息模仿你的口吻。数据仅用于此，可随时关闭。',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
                    color: const Color(0xFF2E5A4C).withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 12),
          
          // 开关
          Switch(
            value: _learnFromHistory,
            onChanged: (value) {
              setState(() => _learnFromHistory = value);
            },
            activeColor: AppColors.pine,
          ),
        ],
      ),
    );
  }
  
  /// 底部按钮
  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 36),
      child: Row(
        children: [
          // 上一步
          Expanded(
            child: OutlinedButton(
              onPressed: () => context.go('/welcome'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink2,
                side: const BorderSide(color: AppColors.line),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('上一步'),
            ),
          ),
          
          const SizedBox(width: 12),
          
          // 下一步
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                // 保存分身创建状态
                final template = _templates[_selectedTemplate];
                final state = AgentCreationState(
                  templateId: template['id'],
                  name: _nameController.text,
                  tone: _tones[_selectedTone],
                  description: _descController.text.isNotEmpty 
                      ? _descController.text 
                      : null,
                  learnFromHistory: _learnFromHistory,
                );
                ref.read(agentCreationProvider.notifier).state = state;
                
                // 跳转到供应商配置
                context.go('/byok-config');
              },
              child: const Text('下一步'),
            ),
          ),
        ],
      ),
    );
  }
}
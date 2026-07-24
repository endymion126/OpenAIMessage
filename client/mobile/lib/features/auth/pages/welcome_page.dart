import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/components.dart';
import '../../../core/network/auth_repository.dart';

/// 欢迎页/登录页
/// 
/// 设计稿：01-welcome.html
/// 功能：
/// - 品牌展示
/// - 手机号输入
/// - 验证码发送
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Stack(
          children: [
            // 温暖光晕装饰
            ..._buildWarmGlows(),
            
            // 内容
            Column(
              children: [
                // 顶部内容
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 58),
                        
                        // 品牌标识
                        _buildBrandSeal(),
                        
                        const SizedBox(height: 34),
                        
                        // 主标题
                        _buildTitle(),
                        
                        const SizedBox(height: 20),
                        
                        // 副标题
                        _buildSlogan(),
                        
                        const SizedBox(height: 40),
                        
                        // 特性列表
                        ..._buildFeatures(),
                      ],
                    ),
                  ),
                ),
                
                // 底部 CTA
                _buildCTA(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 温暖光晕装饰
  List<Widget> _buildWarmGlows() {
    return [
      Positioned(
        top: -100,
        right: -50,
        child: Container(
          width: 300,
          height: 300,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.coral.withOpacity(0.15),
          ),
        ),
      ),
      Positioned(
        bottom: 100,
        left: -80,
        child: Container(
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.pine.withOpacity(0.12),
          ),
        ),
      ),
    ];
  }

  /// 品牌标识
  Widget _buildBrandSeal() {
    return Row(
      children: [
        const BrandSeal(size: 64),
        const SizedBox(width: 14),
        Text(
          'AIMESSAGE',
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: 0.24,
            color: AppColors.ink2,
          ),
        ),
      ],
    );
  }

  /// 主标题
  Widget _buildTitle() {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'NotoSerifSC',
          fontWeight: FontWeight.w900,
          fontSize: 44,
          height: 1.3,
          color: AppColors.warmInk,
        ),
        children: [
          const TextSpan(text: 'AI 先聊，\n'),
          TextSpan(
            text: '人随时接管',
            style: TextStyle(
              color: AppColors.cinnabar,
              background: Paint()
                ..color = AppColors.goldSoft
                ..strokeWidth = 16
                ..style = PaintingStyle.stroke,
            ),
          ),
          const TextSpan(text: '。'),
        ],
      ),
    );
  }

  /// 副标题
  Widget _buildSlogan() {
    return Text(
      '你的分身替你维持连接的温度，\n关键的时刻，永远留给你本人。',
      style: TextStyle(
        fontSize: 15,
        height: 2,
        color: AppColors.ink2,
      ),
    );
  }

  /// 特性列表
  List<Widget> _buildFeatures() {
    final features = [
      {'no': '壹', 'title': '多个分身，各司其职', 'desc': '生活、商务、兴趣……每个分身都有你的人设与语气'},
      {'no': '贰', 'title': '自带大模型 Key', 'desc': 'OpenAI、DeepSeek、通义……模型供应商由你自由选择'},
      {'no': '叁', 'title': '关系资产看得见', 'desc': '健康分、生日管家、年度社交报告，关系不再凭感觉'},
    ];

    return features.map((f) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 编号
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: AppColors.cinnabarSoft,
                border: Border.all(color: AppColors.cinnabar),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: Text(
                  f['no'] as String,
                  style: const TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cinnabar,
                  ),
                ),
              ),
            ),
            
            const SizedBox(width: 14),
            
            // 文字
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f['title'] as String,
                    style: const TextStyle(
                      fontFamily: 'NotoSerifSC',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warmInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    f['desc'] as String,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.55,
                      color: AppColors.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  /// 底部 CTA
  Widget _buildCTA() {
    return Container(
      padding: const EdgeInsets.fromLTRB(30, 26, 30, 40),
      child: Column(
        children: [
          // 手机号输入
          Container(
            padding: const EdgeInsets.fromLTRB(22, 6, 8, 6),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Text(
                  '+86',
                  style: TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 16,
                    color: AppColors.ink2,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  height: 20,
                  width: 1,
                  color: AppColors.line,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: TextStyle(
                      fontFamily: 'Fraunces',
                      fontSize: 16,
                      letterSpacing: 0.08,
                      color: AppColors.warmInk,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: '输入手机号，开启分身之旅',
                      hintStyle: TextStyle(
                        color: AppColors.ink3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 14),
          
          // 获取验证码按钮
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _sendCode,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('获取验证码'),
            ),
          ),
          
          const SizedBox(height: 14),
          
          // 协议
          Text(
            '继续即代表同意 用户协议 与 隐私政策 · AI 生成内容均带标识',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.ink3,
            ),
          ),
        ],
      ),
    );
  }

  /// 发送验证码
  Future<void> _sendCode() async {
    final phone = _phoneController.text.trim();
    if (phone.length != 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入正确的手机号')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 调用真实 API
      final authRepo = ref.read(authRepositoryProvider);
      final result = await authRepo.sendCode(phone: phone, purpose: 'login');
      
      if (!mounted) return;
      
      if (result.success) {
        // 跳转到登录页面，并传递手机号和验证码
        context.go('/login?phone=$phone${result.devCode != null ? '&dev_code=${result.devCode}' : ''}');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message ?? '发送失败')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发送失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
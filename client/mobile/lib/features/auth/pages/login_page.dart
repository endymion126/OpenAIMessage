import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/state/auth_state.dart';
import '../../../core/network/auth_repository.dart';
import '../../../shared/widgets/components.dart';

/// 登录页面（验证码输入）
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _isResending = false;
  int _countdown = 0;
  // 开发模式验证码（仅在开发环境使用）
  // ignore: unused_field
  String? _devCode;
  
  // 从路由参数获取手机号
  String? _phone;
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 从路由参数获取手机号
    final uri = GoRouterState.of(context).uri;
    _phone = uri.queryParameters['phone'];
    
    // 尝试从参数获取 dev_code
    final devCode = uri.queryParameters['dev_code'];
    if (devCode != null) {
      _devCode = devCode;
    }
  }
  
  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final phone = uri.queryParameters['phone'] ?? _phone ?? '';
    final devCode = uri.queryParameters['dev_code'];
    
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.warmInk),
          onPressed: () => context.go('/welcome'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              
              // 标题
              const Text(
                '输入验证码',
                style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warmInk,
                ),
              ),
              
              const SizedBox(height: 12),
              
              // 副标题
              Text(
                '验证码已发送至 +86 $phone',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.ink2,
                ),
              ),
              
              // 开发模式提示
              if (devCode != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.amber, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '开发模式：验证码是 $devCode',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.warmInk,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 40),
              
              // 验证码输入
              Container(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 6),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  style: const TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 24,
                    letterSpacing: 8,
                    color: AppColors.warmInk,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: '000000',
                    hintStyle: TextStyle(
                      color: AppColors.ink3,
                      letterSpacing: 8,
                    ),
                    counterText: '',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // 重新发送
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '没收到验证码？',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.ink3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _countdown > 0
                      ? Text(
                          '${_countdown}s 后重新发送',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.ink3,
                          ),
                        )
                      : TextButton(
                          onPressed: _isResending ? null : _resendCode,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 0),
                          ),
                          child: _isResending
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text(
                                  '重新发送',
                                  style: TextStyle(fontSize: 13),
                                ),
                        ),
                ],
              ),
              
              const SizedBox(height: 40),
              
              // 登录按钮
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('登录'),
                ),
              ),
              
              const Spacer(),
              
              // 底部提示
              Center(
                child: Text(
                  'AI 生成内容均带印章标识',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.ink3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  /// 重新发送验证码
  Future<void> _resendCode() async {
    if (_phone == null) return;
    
    setState(() => _isResending = true);
    
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final result = await authRepo.sendCode(phone: _phone!, purpose: 'login');
      
      if (!mounted) return;
      
      if (result.success) {
        // 开始倒计时
        setState(() => _countdown = 60);
        _startCountdown();
        
        // 显示开发验证码
        if (result.devCode != null) {
          setState(() => _devCode = result.devCode);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('验证码已发送，开发模式验证码: ${result.devCode}')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('验证码已重新发送')),
          );
        }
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
        setState(() => _isResending = false);
      }
    }
  }
  
  /// 开始倒计时
  void _startCountdown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() {
        _countdown--;
      });
      return _countdown > 0;
    });
  }
  
  /// 登录
  Future<void> _login() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入6位验证码')),
      );
      return;
    }
    
    if (_phone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('手机号丢失，请返回重试')),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      // 调用登录 API
      await ref.read(authStateProvider.notifier).login(
        phone: _phone!,
        code: code,
      );
      
      // 检查登录状态
      final authState = ref.read(authStateProvider);
      print('📱 登录后状态: ${authState.runtimeType}');
      
      // 登录成功后，手动跳转到创建分身页面
      // 因为路由重定向可能不会立即触发
      if (authState is AuthAuthenticated) {
        print('✅ 登录成功，准备跳转到 /create-agent');
        if (mounted) {
          print('🚀 执行跳转: context.go("/create-agent")');
          context.go('/create-agent');
        }
      } else if (authState is AuthError) {
        // 登录失败
        print('❌ 登录失败: ${authState.message}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(authState.message)),
          );
        }
      } else if (authState is AuthLoading) {
        print('⏳ 状态仍为加载中');
      } else {
        print('⚠️ 未知状态: ${authState.runtimeType}');
      }
    } catch (e, stackTrace) {
      print('❌ 登录异常: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('登录失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
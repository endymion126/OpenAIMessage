import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../network/auth_repository.dart';

/// 认证状态
sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final User user;
  final String accessToken;
  final String refreshToken;
  final bool hasCompletedOnboarding; // 新增：是否完成引导流程
  final bool hasConfiguredProvider;  // 新增：是否配置了大模型
  
  const AuthAuthenticated({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    this.hasCompletedOnboarding = false,
    this.hasConfiguredProvider = false,
  });
  
  /// 复制并更新引导状态
  AuthAuthenticated copyWith({
    bool? hasCompletedOnboarding,
    bool? hasConfiguredProvider,
  }) {
    return AuthAuthenticated(
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
      hasCompletedOnboarding: hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      hasConfiguredProvider: hasConfiguredProvider ?? this.hasConfiguredProvider,
    );
  }
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

/// 认证状态管理
class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  final AuthRepository _authRepository;
  
  AuthNotifier(this.ref, this._authRepository) : super(const AuthInitial()) {
    _loadStoredAuth();
  }
  
  Future<void> _loadStoredAuth() async {
    state = const AuthLoading();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final accessToken = prefs.getString('access_token');
      final userJson = prefs.getString('user');
      
      if (accessToken != null && userJson != null) {
        // 检查 token 是否过期
        if (_isTokenExpired(accessToken)) {
          print('⚠️ Token 已过期，清除认证状态');
          await logout();
          return;
        }
        
        final user = User.fromJson(
          Map<String, dynamic>.from(jsonDecode(userJson)),
        );
        final refreshToken = prefs.getString('refresh_token') ?? '';
        final hasCompletedOnboarding = prefs.getBool('has_completed_onboarding') ?? false;
        final hasConfiguredProvider = prefs.getBool('has_configured_provider') ?? false;
        
        state = AuthAuthenticated(
          user: user,
          accessToken: accessToken,
          refreshToken: refreshToken,
          hasCompletedOnboarding: hasCompletedOnboarding,
          hasConfiguredProvider: hasConfiguredProvider,
        );
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      state = const AuthUnauthenticated();
    }
  }
  
  /// 检查 token 是否过期
  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      
      // 解码 payload
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final data = Map<String, dynamic>.from(jsonDecode(payload));
      
      final exp = data['exp'] as int?;
      if (exp == null) return true;
      
      final expTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      final now = DateTime.now();
      
      // 提前 5 分钟判定为过期，避免边界情况
      return now.isAfter(expTime.subtract(const Duration(minutes: 5)));
    } catch (e) {
      print('❌ Token 解析失败: $e');
      return true;
    }
  }
  
  Future<void> login({
    required String phone,
    required String code,
  }) async {
    state = const AuthLoading();
    
    try {
      print('🔑 开始登录: phone=$phone, code=$code');
      final result = await _authRepository.login(phone: phone, code: code);
      
      print('📡 登录结果: success=${result.success}, user=${result.user?.id}, token=${result.accessToken != null}');
      
      if (result.success && result.accessToken != null && result.user != null) {
        // 保存到本地存储
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', result.accessToken!);
        if (result.refreshToken != null) {
          await prefs.setString('refresh_token', result.refreshToken!);
        }
        await prefs.setString('user', jsonEncode(result.user!.toJson()));
        
        // 新用户，默认未完成引导
        await prefs.setBool('has_completed_onboarding', false);
        
        print('✅ 登录成功，创建 AuthAuthenticated 状态');
        state = AuthAuthenticated(
          user: result.user!,
          accessToken: result.accessToken!,
          refreshToken: result.refreshToken ?? '',
          hasCompletedOnboarding: false, // 明确设置
          hasConfiguredProvider: false,
        );
        print('✅ 状态已更新: ${state.runtimeType}');
      } else {
        print('❌ 登录失败: ${result.message}');
        state = AuthError(result.message ?? '登录失败');
      }
    } catch (e, stackTrace) {
      print('❌ 登录异常: $e');
      print('Stack trace: $stackTrace');
      state = AuthError('登录失败: $e');
    }
  }
  
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user');
    await prefs.remove('has_completed_onboarding');
    await prefs.remove('has_configured_provider');
    
    state = const AuthUnauthenticated();
  }
  
  /// 完成引导流程
  Future<void> completeOnboarding() async {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_completed_onboarding', true);
      
      state = currentState.copyWith(hasCompletedOnboarding: true);
    }
  }
  
  /// 完成供应商配置
  Future<void> completeProviderConfig() async {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_configured_provider', true);
      
      state = currentState.copyWith(hasConfiguredProvider: true);
    }
  }
  
  Future<void> sendCode(String phone) async {
    final result = await _authRepository.sendCode(phone: phone, purpose: 'login');
    if (!result.success) {
      throw Exception(result.message);
    }
  }
}

/// Providers
final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return AuthNotifier(ref, authRepo);
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider) is AuthAuthenticated;
});

final currentUserProvider = Provider<User?>((ref) {
  final state = ref.watch(authStateProvider);
  if (state is AuthAuthenticated) {
    return state.user;
  }
  return null;
});
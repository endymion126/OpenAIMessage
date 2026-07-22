import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 用户状态
class User {
  final String id;
  final String phone;
  final String nickname;
  final String? avatar;
  
  const User({
    required this.id,
    required this.phone,
    required this.nickname,
    this.avatar,
  });
  
  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String,
    phone: json['phone'] as String,
    nickname: json['nickname'] as String,
    avatar: json['avatar'] as String?,
  );
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'phone': phone,
    'nickname': nickname,
    'avatar': avatar,
  };
}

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
  
  const AuthAuthenticated({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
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
  
  AuthNotifier(this.ref) : super(const AuthInitial()) {
    _loadStoredAuth();
  }
  
  Future<void> _loadStoredAuth() async {
    state = const AuthLoading();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final accessToken = prefs.getString('access_token');
      final userJson = prefs.getString('user');
      
      if (accessToken != null && userJson != null) {
        final user = User.fromJson(
          Map<String, dynamic>.from(
            // 简化处理，实际应该用 jsonDecode
            {'id': 'u_1', 'phone': '138****1234', 'nickname': '用户'},
          ),
        );
        state = AuthAuthenticated(
          user: user,
          accessToken: accessToken,
          refreshToken: prefs.getString('refresh_token') ?? '',
        );
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      state = const AuthUnauthenticated();
    }
  }
  
  Future<void> login({
    required String phone,
    required String code,
  }) async {
    state = const AuthLoading();
    
    try {
      // TODO: 调用实际 API
      await Future.delayed(const Duration(seconds: 1));
      
      // 模拟登录成功
      const user = User(
        id: 'u_1',
        phone: phone,
        nickname: '用户${phone.substring(phone.length - 4)}',
      );
      
      // 保存到本地
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', 'mock_access_token');
      await prefs.setString('refresh_token', 'mock_refresh_token');
      await prefs.setString('user', 'mock_user_data');
      
      state = const AuthAuthenticated(
        user: user,
        accessToken: 'mock_access_token',
        refreshToken: 'mock_refresh_token',
      );
    } catch (e) {
      state = AuthError('登录失败: $e');
    }
  }
  
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user');
    
    state = const AuthUnauthenticated();
  }
  
  void sendCode(String phone) {
    // TODO: 调用发送验证码 API
  }
}

/// Providers
final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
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
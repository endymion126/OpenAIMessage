# 登录流程修复说明

## 问题描述
验证码输入后没有进入分身创建页面。

## 根本原因
登录成功后的手动跳转逻辑与路由重定向逻辑冲突。

### 原有问题代码（login_page.dart）
```dart
// 检查登录状态
final authState = ref.read(authStateProvider);
if (authState is AuthAuthenticated) {
  // 登录成功，跳转到创建分身（新用户引导流程）
  if (mounted) {
    context.go('/create-agent'); // ❌ 手动跳转
  }
}
```

### 问题分析
1. **登录成功** → 状态更新为 `AuthAuthenticated`
2. **手动跳转** → `context.go('/create-agent')`
3. **路由重定向** → 同时触发，检测到已登录但未完成引导
4. **冲突** → 两个跳转逻辑同时执行，导致页面状态混乱

## 修复方案

### 1. 移除手动跳转（login_page.dart）
```dart
// 检查登录状态
final authState = ref.read(authStateProvider);
if (authState is AuthError) {
  // 登录失败处理
  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(authState.message)),
    );
  }
}
// 注意：登录成功后不手动跳转，让路由重定向逻辑自动处理
// 新用户（hasCompletedOnboarding=false）会被重定向到 /create-agent
// 老用户（hasCompletedOnboarding=true）会被重定向到 /home
```

### 2. 完善路由重定向逻辑（app_router.dart）
```dart
// 重定向逻辑
redirect: (context, state) {
  final isAuthenticated = authState is AuthAuthenticated;
  final hasCompletedOnboarding = authState is AuthAuthenticated 
      ? authState.hasCompletedOnboarding 
      : false;
  
  final isOnWelcome = state.matchedLocation == '/welcome';
  final isOnLogin = state.matchedLocation == '/login';
  final isOnCreateAgent = state.matchedLocation == '/create-agent';
  final isOnByok = state.matchedLocation == '/byok-config';
  
  // 未登录时，重定向到欢迎页
  if (!isAuthenticated && !isOnWelcome && !isOnLogin) {
    return '/welcome';
  }
  
  // 已登录但未完成引导，重定向到创建分身
  if (isAuthenticated && !hasCompletedOnboarding && !isOnCreateAgent && !isOnByok) {
    return '/create-agent';
  }
  
  // 已登录且已完成引导，重定向到首页
  if (isAuthenticated && hasCompletedOnboarding && (isOnWelcome || isOnLogin || isOnCreateAgent || isOnByok)) {
    return '/home';
  }
  
  // 未登录用户在引导页面，重定向到欢迎页
  if (!isAuthenticated && (isOnCreateAgent || isOnByok)) {
    return '/welcome';
  }
  
  return null;
},
```

## 完整引导流程

### 新用户流程
```
用户打开应用
    ↓
/welcome（欢迎页）
    ↓ 输入手机号
发送验证码
    ↓
/login（验证码输入）
    ↓ 验证成功
状态更新：AuthAuthenticated(hasCompletedOnboarding=false)
    ↓ 路由重定向检测
自动跳转到 /create-agent ✅
    ↓ 完成分身创建
/create-agent → /byok-config
    ↓ 完成BYOK配置
调用 completeOnboarding()
状态更新：hasCompletedOnboarding=true
    ↓ 路由重定向检测
自动跳转到 /home ✅
```

### 老用户流程
```
用户打开应用
    ↓ 加载本地存储
检测到 access_token 和 user
    ↓
状态更新：AuthAuthenticated(hasCompletedOnboarding=true)
    ↓ 路由重定向检测
直接跳转到 /home ✅
```

## 验证步骤

### 1. 新用户测试
```bash
# 1. 清除应用数据
adb shell pm clear com.example.aimessage

# 2. 打开应用
# 预期：显示欢迎页

# 3. 输入手机号，点击"获取验证码"
# 预期：跳转到验证码输入页

# 4. 输入验证码，点击"登录"
# 预期：自动跳转到创建分身页面 ✅

# 5. 完成分身创建，点击"下一步"
# 预期：跳转到BYOK配置页

# 6. 完成配置或跳过，点击"完成"
# 预期：自动跳转到消息首页 ✅
```

### 2. 老用户测试
```bash
# 1. 关闭应用
# 2. 重新打开应用
# 预期：直接进入消息首页（不经过引导流程）✅
```

## 状态持久化

### SharedPreferences 键值
```dart
// 登录状态
'access_token'         - 访问令牌
'refresh_token'        - 刷新令牌
'user'                 - 用户信息 JSON

// 引导状态
'has_completed_onboarding' - 是否完成引导（bool）
'has_configured_provider'  - 是否配置供应商（bool）
```

### 状态读取（应用启动时）
```dart
Future<void> _loadStoredAuth() async {
  final prefs = await SharedPreferences.getInstance();
  final accessToken = prefs.getString('access_token');
  final userJson = prefs.getString('user');
  
  if (accessToken != null && userJson != null) {
    final hasCompletedOnboarding = prefs.getBool('has_completed_onboarding') ?? false;
    final hasConfiguredProvider = prefs.getBool('has_configured_provider') ?? false;
    
    state = AuthAuthenticated(
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
      hasCompletedOnboarding: hasCompletedOnboarding, // ✅ 持久化读取
      hasConfiguredProvider: hasConfiguredProvider,
    );
  }
}
```

## 修改文件列表

| 文件 | 修改内容 |
|------|----------|
| `lib/features/auth/pages/login_page.dart` | 移除手动跳转逻辑 |
| `lib/core/router/app_router.dart` | 新增未登录用户在引导页面的重定向 |

## 编译验证
```bash
cd client/mobile
flutter analyze  # ✅ 0 errors, 1 warning
flutter build apk --release  # ✅ 成功
```

## 关键要点

1. **单一路由控制** - 登录成功后不手动跳转，让路由重定向逻辑统一处理
2. **状态驱动跳转** - 根据 `hasCompletedOnboarding` 字段自动决定跳转目标
3. **持久化状态** - 引导状态存储在 SharedPreferences，应用重启不丢失
4. **防御性编程** - 添加未登录用户在引导页面的重定向，防止状态异常

## 预期效果

- ✅ 新用户登录后自动进入分身创建页面
- ✅ 完成引导后自动跳转首页
- ✅ 老用户重新打开应用直接进入首页
- ✅ 状态持久化，重启应用不丢失引导进度
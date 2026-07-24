# 用户模型修复 - 解决登录 API 解析失败

## 问题现象

从日志中发现登录 API 返回数据解析失败：
```
📡 登录结果: success=false, user=null, token=false
❌ 登录失败: type 'Null' is not a subtype of type 'String' in type cast
```

## 根本原因

**后端返回的用户数据结构：**
```go
type UserResponse struct {
    ID       string `json:"id"`
    Phone    string `json:"phone"`
    Nickname string `json:"nickname"`
    Avatar   string `json:"avatar,omitempty"`
}
```

**客户端原有的用户模型：**
```dart
class User {
  final String id;
  final String phone;
  final String nickname;
  final String? avatar;
  final String? avatarColor;  // ❌ 后端没有返回
  final DateTime createdAt;    // ❌ 后端没有返回，且为非空类型
}
```

**问题：**
1. `createdAt` 字段在后端没有返回，客户端定义为非空 `DateTime` 类型，导致解析失败
2. `avatarColor` 字段后端没有返回，虽然定义为可空，但整体解析失败

## 修复方案

### 修改客户端用户模型（user.dart）

```dart
@JsonSerializable()
class User {
  final String id;
  final String phone;
  final String nickname;
  final String? avatar;
  
  // 可选字段，后端可能不返回
  @JsonKey(name: 'avatar_color')
  final String? avatarColor;
  
  @JsonKey(name: 'created_at')
  final DateTime? createdAt;  // 改为可空类型
  
  User({
    required this.id,
    required this.phone,
    required this.nickname,
    this.avatar,
    this.avatarColor,
    this.createdAt,  // 移除 required
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  
  Map<String, dynamic> toJson() => _$UserToJson(this);
}
```

### 关键修改点

1. **`createdAt` 改为可空类型**
   - 原代码：`final DateTime createdAt;`
   - 修复后：`final DateTime? createdAt;`
   - 原因：后端登录接口不返回此字段

2. **添加 JSON 字段映射**
   - 使用 `@JsonKey` 注解确保字段名匹配
   - `avatar_color` 和 `created_at` 与后端字段名对应

3. **移除 `required` 关键字**
   - 可选字段不需要 `required`

## 重新生成序列化代码

```bash
cd client/mobile
flutter pub run build_runner build --delete-conflicting-outputs
```

**输出：**
```
[INFO] Succeeded after 8.4s with 115 outputs (342 actions)
```

## 验证步骤

### 1. 重新安装 APK
```bash
adb install -r client/mobile/build/app/outputs/flutter-apk/app-release.apk
```

### 2. 测试登录流程
```
1. 打开应用 → 显示欢迎页
2. 输入手机号：18621273061
3. 点击"获取验证码"
4. 输入验证码：867518
5. 点击"登录"
```

### 3. 查看调试日志
```bash
adb logcat -c && adb logcat | grep -E "(🔑|📡|✅|❌)"
```

**预期日志：**
```
🔑 开始登录: phone=18621273061, code=867518
📡 登录结果: success=true, user=<user_id>, token=true
✅ 登录成功，创建 AuthAuthenticated 状态
✅ 状态已更新: AuthAuthenticated
✅ 登录成功，准备跳转到 /create-agent
🚀 执行跳转: context.go("/create-agent")
🔄 路由重定向检测: path=/create-agent, authenticated=true, onboarding=false
✅ 无需重定向
```

## 后端 API 返回示例

**POST /v1/auth/login**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIs...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIs...",
  "expires_in": 900,
  "user": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "phone": "18621273061",
    "nickname": "3061",
    "avatar": ""
  }
}
```

**注意：** `user` 对象中不包含 `avatar_color` 和 `created_at` 字段

## 字段对应表

| 后端字段 | 客户端字段 | 类型 | 说明 |
|---------|-----------|------|------|
| `id` | `id` | `String` | ✅ 必需 |
| `phone` | `phone` | `String` | ✅ 必需 |
| `nickname` | `nickname` | `String` | ✅ 必需 |
| `avatar` | `avatar` | `String?` | ✅ 可空 |
| - | `avatarColor` | `String?` | ⚠️ 可选，后端不返回 |
| - | `createdAt` | `DateTime?` | ⚠️ 可选，后端不返回 |

## 编译验证

```bash
make build-flutter
```

**输出：**
```
✓ Built build/app/outputs/flutter-apk/app-release.apk (57.1MB)
```

## 修改文件

- `/lib/core/models/user.dart` - 修改用户模型字段为可空

## 经验教训

1. **前后端数据结构要对齐** - 字段名、类型必须一致
2. **可选字段要定义为可空** - 后端不返回的字段应为 `?` 类型
3. **使用 `@JsonKey` 注解** - 确保字段名映射正确
4. **开发模式下添加调试日志** - 快速定位解析问题

## 后续建议

1. **统一数据模型定义** - 建议使用 OpenAPI/Swagger 生成客户端模型
2. **添加单元测试** - 测试 JSON 序列化/反序列化
3. **API 文档同步** - 确保前后端文档一致

---

**修复时间：** 2026-07-23  
**验证状态：** ✅ 构建成功，等待真机测试
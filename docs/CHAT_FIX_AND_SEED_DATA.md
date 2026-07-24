# 聊天页面修复 + 好友数据模拟

## 问题总结

聊天页面报错：`type 'Null' is not a subtype of type 'String' in type cast`

---

## 根本原因

**前端模型与后端API返回的字段名不匹配**

### Conversation 模型问题
```dart
// ❌ 原有代码
final String? lastMessage;
final DateTime? lastMessageTime;
final int unreadCount;
final DateTime updatedAt;
```

**后端返回：**
```json
{
  "last_message": "消息内容",
  "last_message_time": "2026-07-23T...",
  "unread": 3,
  "updated_at": "2026-07-23T..."
}
```

### Message 模型问题
```dart
// ❌ 原有代码
final String conversationId;
final String senderType;
```

**后端返回：**
```json
{
  "conversation_id": "...",
  "sender_type": "human"
}
```

---

## 修复方案

### 1. 修复 Conversation 模型

**文件：** `lib/core/models/conversation.dart`

```dart
@JsonKey(name: 'last_message')
final String? lastMessage;

@JsonKey(name: 'last_message_time')
final DateTime? lastMessageTime;

@JsonKey(name: 'unread')
final int unreadCount;

@JsonKey(name: 'updated_at')
final DateTime updatedAt;

@JsonKey(name: 'is_pinned')
final bool isPinned;

@JsonKey(name: 'is_muted')
final bool isMuted;

@JsonKey(name: 'host_agent_id')
final String? hostingAgentId;

@JsonKey(name: 'host_agent_name')
final String? hostingAgentName;
```

### 2. 修复 Message 模型

**文件：** `lib/core/models/message.dart`

```dart
@JsonKey(name: 'conversation_id')
final String conversationId;

@JsonKey(name: 'sender_type')
final String senderType;

@JsonKey(name: 'sender_uid')
final String? senderUid;

@JsonKey(name: 'agent_id')
final String? agentId;

@JsonKey(name: 'created_at')
final DateTime createdAt;
```

### 3. 重新生成序列化代码

```bash
cd client/mobile
flutter pub run build_runner build --delete-conflicting-outputs
```

---

## 模拟数据生成

### SQL 种子脚本

**文件：** `server/scripts/seed_data.sql`

**包含内容：**
1. ✅ 4个测试用户（小明、小红、小李、小王）
2. ✅ 双向好友关系
3. ✅ 3个会话（2个普通会话 + 1个AI托管会话）
4. ✅ 10条测试消息
5. ✅ 1个AI分身

**执行方式：**
```bash
psql -U aimessage -d aimessage_dev -f server/scripts/seed_data.sql
```

### 数据结构

**会话1：小明 ↔ 小红**
- 4条消息
- 最新：小明 "听起来不错！加油！💪"

**会话2：小明 ↔ 小李**
- 3条消息
- 最新：小李 "上次那家川菜馆不错，我订位了"

**会话3：小明 ↔ 小王（AI托管）**
- 小王开启AI托管模式
- AI小助手自动回复
- 3条消息（1条小王 + 2条AI）

---

## 后端 API 对齐

### 会话列表接口
**GET /v1/conversations**

**返回格式：**
```json
{
  "data": [
    {
      "id": "c0000000-...",
      "type": "direct",
      "mode": "human",
      "updated_at": "2026-07-23T09:00:00Z",
      "last_message": "听起来不错！加油！💪",
      "last_message_time": "2026-07-23T08:30:00Z",
      "unread": 0
    }
  ]
}
```

### 消息列表接口
**GET /v1/conversations/:id/messages**

**返回格式：**
```json
{
  "data": [
    {
      "id": "gen_random_uuid",
      "conversation_id": "c0000000-...",
      "seq": 1,
      "sender_type": "human",
      "sender_uid": "a0000000-...",
      "body": {
        "type": "text",
        "content": "你好！最近怎么样？"
      },
      "created_at": "2026-07-23T07:00:00Z"
    }
  ]
}
```

---

## 修改文件列表

| 文件 | 修改类型 | 说明 |
|------|---------|------|
| `conversation.dart` | 模型修复 | 添加@JsonKey注解，匹配后端字段名 |
| `message.dart` | 模型修复 | 添加@JsonKey注解，匹配后端字段名 |
| `seed_data.sql` | 新建 | 模拟数据SQL脚本 |
| `seed_data.go` | 新建 | Go版本种子脚本（已废弃） |

---

## 验证结果

### Lint 检查
```bash
make lint-flutter
```
- ✅ **Errors: 0**
- ⚠️ Warnings: 1 (非本次修改)

### Build 检查
```bash
make build-flutter
```
- ✅ **构建成功**
- ✅ APK: `app-release.apk (57.1MB)`

---

## 测试步骤

### 1. 导入模拟数据
```bash
psql -U aimessage -d aimessage_dev -f server/scripts/seed_data.sql
```

### 2. 启动后端
```bash
cd server
make run
```

### 3. 安装新APK
```bash
adb install -r client/mobile/build/app/outputs/flutter-apk/app-release.apk
```

### 4. 测试流程
```
1. 登录（手机号：18621273061，验证码：任意6位）
2. 进入首页 → 查看会话列表
3. 点击会话 → 查看聊天记录
4. 测试发送消息
5. 测试AI托管会话（第3个会话）
```

---

## 预期效果

### 会话列表显示
```
小红
听起来不错！加油！💪
30分钟前

小李
上次那家川菜馆不错，我订位了
10分钟前

小王 [AI托管]
小王说他会尽快回复您...
5分钟前
```

### 聊天页面显示
- ✅ 消息正常加载
- ✅ 时间显示正确
- ✅ 发送者区分（左侧/右侧）
- ✅ AI消息标识（印章角标）

---

## 后续优化建议

1. **添加好友页面** - 搜索手机号添加好友
2. **好友列表页面** - 查看所有好友
3. **创建会话** - 从好友列表发起聊天
4. **消息已读回执** - 显示已读/未读状态
5. **消息撤回** - 长按消息撤回
6. **消息转发** - 转发给其他好友

---

## 经验教训

1. **前后端字段名统一** - 使用OpenAPI规范
2. **添加@JsonKey注解** - 确保JSON字段映射正确
3. **模拟数据先行** - 开发前先准备测试数据
4. **集成测试覆盖** - 测试完整API调用链路

---

**修复完成时间：** 2026-07-23  
**验证状态：** ✅ 编译通过，构建成功  
**测试状态：** ⏳ 等待后端数据导入测试
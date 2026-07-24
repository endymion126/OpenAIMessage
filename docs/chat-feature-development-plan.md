# 聊天功能开发计划

## 一、当前实现状态

### 已完成

#### 后端 API
| 功能 | 端点 | 状态 |
|------|------|------|
| 获取会话列表 | `GET /v1/conversations` | ✅ 完成 |
| 创建会话 | `POST /v1/conversations` | ✅ 完成 |
| 获取会话详情 | `GET /v1/conversations/:id` | ✅ 完成 |
| 更新托管设置 | `PATCH /v1/conversations/:id/hosting` | ✅ 完成 |
| 获取消息列表 | `GET /v1/conversations/:id/messages` | ✅ 完成 |
| 发送消息 | `POST /v1/conversations/:id/messages` | ✅ 完成 |
| WebSocket 实时推送 | `WS /ws` | ✅ 完成 |

#### 前端页面
| 页面 | 文件 | 状态 |
|------|------|------|
| 会话列表页 | `home_page.dart` | ⚠️ 基本完成 |
| 聊天页面 | `chat_page.dart` | ⚠️ 基本完成 |

#### 数据模型
| 模型 | 状态 |
|------|------|
| Conversation | ✅ 完成 |
| Message | ✅ 完成 |
| WebSocket Manager | ✅ 完成 |

### 待完善

#### 会话列表页 (home_page.dart)
- [ ] 搜索会话功能
- [ ] 创建新会话功能
- [ ] AI 状态卡片动态数据
- [ ] "分身已处理"列表
- [ ] 会话置顶/取消置顶
- [ ] 会话删除

#### 聊天页面 (chat_page.dart)
- [ ] 消息状态显示（发送中、已发送、失败）
- [ ] 消息发送失败重试
- [ ] 历史消息加载（上滑加载更多）
- [ ] 图片消息支持
- [ ] 视频消息支持
- [ ] 语音消息支持
- [ ] 消息长按操作（复制、撤回、删除）
- [ ] 话题灵感动态获取
- [ ] 表情选择器
- [ ] 消息引用/回复
- [ ] 消息转发
- [ ] 消息撤回（2分钟内）

#### 好友功能
- [ ] 添加好友（搜索手机号/用户ID）
- [ ] 好友申请列表
- [ ] 通过/拒绝好友申请
- [ ] 好友列表
- [ ] 删除好友
- [ ] 设置备注名

#### 群组功能
- [ ] 创建群聊
- [ ] 邀请成员
- [ ] 移除成员
- [ ] 群成员列表
- [ ] 群名称/头像设置
- [ ] 退出群聊
- [ ] 解散群聊（群主）

#### 后端 API
- [ ] `PATCH /v1/conversations/:id` - 更新会话（置顶、免打扰）
- [ ] `DELETE /v1/conversations/:id` - 删除会话
- [ ] `PATCH /v1/messages/:id` - 撤回/编辑消息
- [ ] `DELETE /v1/messages/:id` - 删除消息
- [ ] `POST /v1/upload` - 上传文件（图片、视频）
- [ ] `POST /v1/friends/request` - 发送好友申请
- [ ] `GET /v1/friends/requests` - 获取好友申请列表
- [ ] `POST /v1/friends/requests/:id/accept` - 接受好友申请
- [ ] `POST /v1/friends/requests/:id/reject` - 拒绝好友申请
- [ ] `GET /v1/friends` - 获取好友列表
- [ ] `DELETE /v1/friends/:id` - 删除好友
- [ ] `PATCH /v1/friends/:id` - 设置备注名
- [ ] `POST /v1/groups` - 创建群聊
- [ ] `GET /v1/groups/:id/members` - 获取群成员
- [ ] `POST /v1/groups/:id/members` - 邀请成员
- [ ] `DELETE /v1/groups/:id/members/:uid` - 移除成员
- [ ] `POST /v1/groups/:id/leave` - 退出群聊
- [ ] `DELETE /v1/groups/:id` - 解散群聊

---

## 二、开发任务

### Phase 1: 基础功能补全 (4-5小时)

#### 1.1 消息状态与重试 (1.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 消息状态UI | `chat_page.dart` | 显示发送中动画、成功/失败图标 |
| 发送失败重试 | `message_state.dart` | 点击失败消息重新发送 |
| 本地消息缓存 | `message_repository.dart` | 使用 Hive 缓存历史消息 |

```dart
// 消息状态显示
enum MessageStatus {
  sending,    // 发送中（显示loading）
  sent,       // 已发送（显示✓）
  delivered,  // 已送达（显示✓✓）
  read,       // 已读（显示✓✓蓝色）
  failed,     // 发送失败（显示红色感叹号，点击重试）
}
```

#### 1.2 历史消息加载 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 上滑加载更多 | `chat_page.dart` | 监听滚动，触发加载 |
| 分页逻辑 | `message_state.dart` | 已有 `loadMore()` 方法，需对接 |
| 加载指示器 | `chat_page.dart` | 顶部显示加载中 |

#### 1.3 会话管理 (1.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 会话置顶 | `home_page.dart`, `conversation_handler.go` | 长按会话 → 置顶/取消置顶 |
| 会话删除 | `home_page.dart`, `conversation_handler.go` | 长按会话 → 删除 |
| 会话免打扰 | `home_page.dart`, `conversation_handler.go` | 长按会话 → 免打扰 |

#### 1.4 搜索会话 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 搜索UI | `home_page.dart` | 搜索框、搜索结果列表 |
| 搜索逻辑 | `conversation_state.dart` | 本地过滤会话 |
| 后端搜索 | `conversation_handler.go` | 可选：服务端搜索 |

---

### Phase 2: 多媒体消息 (3-4小时)

#### 2.1 图片消息 (2小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 图片选择 | `chat_page.dart` | 使用 `image_picker` |
| 图片预览 | `chat_page.dart` | 全屏预览、缩放 |
| 图片压缩 | `message_repository.dart` | 压缩后上传 |
| 上传接口 | 后端 + 前端 | `POST /v1/upload` |
| 图片显示 | `chat_page.dart` | 消息气泡显示图片 |

#### 2.2 视频消息 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 视频选择 | `chat_page.dart` | 选择或录制视频 |
| 视频压缩 | `message_repository.dart` | 压缩后上传 |
| 视频播放 | `chat_page.dart` | 内嵌播放器 |

#### 2.3 语音消息 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 录音功能 | `chat_page.dart` | 长按录音、松开发送 |
| 语音播放 | `chat_page.dart` | 点击播放、进度显示 |
| 语音波形 | `chat_page.dart` | 显示语音波形 |

---

### Phase 3: 消息操作 (2-3小时)

#### 3.1 消息长按菜单 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 长按菜单 | `chat_page.dart` | 显示操作菜单 |
| 复制消息 | - | 复制文本到剪贴板 |
| 撤回消息 | `message_handler.go` | 2分钟内可撤回 |
| 删除消息 | `message_handler.go` | 仅删除本地 |

#### 3.2 消息引用回复 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 引用UI | `chat_page.dart` | 显示被引用消息 |
| 发送引用 | `message_state.dart` | 包含 `reply_to` 字段 |
| 显示引用 | `chat_page.dart` | 消息气泡显示引用 |

#### 3.3 消息转发 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 选择转发目标 | `chat_page.dart` | 显示会话列表 |
| 转发逻辑 | `message_state.dart` | 发送到目标会话 |

---

### Phase 4: 体验优化 (2-3小时)

#### 4.1 话题灵感 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| API接口 | 后端 | `GET /v1/topics/suggestions` |
| 动态获取 | `chat_page.dart` | 根据会话上下文生成 |
| 点击使用 | `chat_page.dart` | 填充到输入框 |

#### 4.2 表情选择器 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 表情面板 | `chat_page.dart` | 底部弹出表情列表 |
| 表情发送 | - | 插入到输入框 |

#### 4.3 会话卡片优化 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 动态数据 | `home_page.dart` | 从API获取托管状态 |
| 分身日报 | `home_page.dart` | 显示分身工作日报 |

---

### Phase 5: 好友功能 (4-5小时)

#### 5.1 添加好友 (1.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 搜索页面 | `friend_search_page.dart` | 搜索手机号/用户ID |
| 搜索API | `friend_handler.go` | `GET /v1/users/search?q=xxx` |
| 发送申请 | `friend_handler.go` | `POST /v1/friends/request` |
| 申请状态 | - | 显示申请已发送 |

#### 5.2 好友申请处理 (1.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 申请列表页 | `friend_requests_page.dart` | 显示待处理申请 |
| 列表API | `friend_handler.go` | `GET /v1/friends/requests` |
| 接受申请 | `friend_handler.go` | `POST /v1/friends/requests/:id/accept` |
| 拒绝申请 | `friend_handler.go` | `POST /v1/friends/requests/:id/reject` |
| WebSocket通知 | - | 实时推送新申请 |

#### 5.3 好友列表管理 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 好友列表页 | `friends_page.dart` | 显示所有好友 |
| 列表API | `friend_handler.go` | `GET /v1/friends` |
| 删除好友 | `friend_handler.go` | `DELETE /v1/friends/:id` |
| 设置备注 | `friend_handler.go` | `PATCH /v1/friends/:id` |

#### 5.4 好友入口 (0.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 通讯录Tab | `home_page.dart` | 添加通讯录入口 |
| 好友快捷操作 | - | 点击好友发起聊天 |

---

### Phase 6: 群组功能 (4-5小时)

#### 6.1 创建群聊 (1.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 选择成员页 | `group_create_page.dart` | 从好友列表选择 |
| 创建API | `group_handler.go` | `POST /v1/groups` |
| 群信息设置 | - | 群名称、头像 |

#### 6.2 群成员管理 (1.5小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 成员列表页 | `group_members_page.dart` | 显示群成员 |
| 成员API | `group_handler.go` | `GET /v1/groups/:id/members` |
| 邀请成员 | `group_handler.go` | `POST /v1/groups/:id/members` |
| 移除成员 | `group_handler.go` | `DELETE /v1/groups/:id/members/:uid` |

#### 6.3 群设置 (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 群设置页 | `group_settings_page.dart` | 群名称、头像、公告 |
| 更新API | `group_handler.go` | `PATCH /v1/groups/:id` |
| 退出群聊 | `group_handler.go` | `POST /v1/groups/:id/leave` |
| 解散群聊 | `group_handler.go` | `DELETE /v1/groups/:id` |

#### 6.4 群聊UI (1小时)

| 任务 | 文件 | 说明 |
|------|------|------|
| 群聊消息UI | `chat_page.dart` | 显示发送者昵称 |
| 群头像 | `home_page.dart` | 多人头像拼接 |
| @提及 | `chat_page.dart` | @成员提醒 |

---

## 三、文件结构

```
client/mobile/lib/features/chat/
├── pages/
│   ├── home_page.dart           # 会话列表页
│   ├── chat_page.dart           # 聊天页面
│   ├── image_preview_page.dart  # 图片预览页
│   └── search_page.dart         # 搜索页
├── widgets/
│   ├── message_bubble.dart      # 消息气泡组件
│   ├── message_input.dart       # 输入框组件
│   ├── voice_recorder.dart      # 语音录制组件
│   └── emoji_picker.dart        # 表情选择器
├── models/
│   └── message.dart             # 消息模型（已有）
└── providers/
    └── message_state.dart       # 消息状态（已有）

client/mobile/lib/features/friends/
├── pages/
│   ├── friends_page.dart           # 好友列表页
│   ├── friend_search_page.dart     # 搜索添加好友页
│   ├── friend_requests_page.dart   # 好友申请列表页
│   └── friend_profile_page.dart    # 好友详情页
├── models/
│   └── friendship.dart             # 好友关系模型
└── providers/
    └── friends_provider.dart       # 好友状态管理

client/mobile/lib/features/groups/
├── pages/
│   ├── group_create_page.dart      # 创建群聊页
│   ├── group_members_page.dart     # 群成员列表页
│   └── group_settings_page.dart    # 群设置页
├── models/
│   └── group.dart                  # 群组模型
└── providers/
    └── groups_provider.dart        # 群组状态管理

server/internal/handlers/
├── conversation_handler.go      # 会话API（已有）
├── message_handler.go           # 消息API（已有）
├── upload_handler.go            # 上传API（新增）
├── friend_handler.go            # 好友API（新增）
└── group_handler.go             # 群组API（新增）
```

---

## 四、预估工时

| 阶段 | 工时 | 优先级 |
|------|------|--------|
| Phase 1: 基础功能补全 | 4-5 小时 | 🔴 高 |
| Phase 2: 多媒体消息 | 3-4 小时 | 🟡 中 |
| Phase 3: 消息操作 | 2-3 小时 | 🟡 中 |
| Phase 4: 体验优化 | 2-3 小时 | 🟢 低 |
| Phase 5: 好友功能 | 4-5 小时 | 🔴 高 |
| Phase 6: 群组功能 | 4-5 小时 | 🟡 中 |
| **总计** | **19-25 小时** | - |

---

## 五、技术要点

### 消息状态管理

```dart
// 发送消息流程
1. 用户输入 → 创建本地消息（status: sending）
2. 显示乐观更新 → UI立即显示消息
3. WebSocket发送 → 等待服务器确认
4. 收到确认 → 更新状态为 sent
5. 失败 → 更新状态为 failed，显示重试按钮
```

### 图片上传流程

```dart
// 图片消息流程
1. 选择图片 → 显示预览
2. 压缩图片 → 生成缩略图
3. 上传图片 → POST /v1/upload → 获取URL
4. 发送消息 → body: {type: 'image', url: '...', thumbnail: '...'}
```

### 会话长按菜单

```dart
// Flutter实现
GestureDetector(
  onLongPress: () => showModalBottomSheet(
    context: context,
    builder: (context) => Column(
      children: [
        ListTile(title: '置顶', onTap: _pin),
        ListTile(title: '免打扰', onTap: _mute),
        ListTile(title: '删除', onTap: _delete),
      ],
    ),
  ),
)
```

---

## 六、依赖包

```yaml
# pubspec.yaml 新增依赖
dependencies:
  image_picker: ^1.0.0       # 图片/视频选择
  video_player: ^2.8.0       # 视频播放
  flutter_sound: ^9.0.0      # 语音录制
  photo_view: ^0.14.0        # 图片预览缩放
  path_provider: ^2.1.0      # 文件路径
  hive: ^2.2.0               # 本地缓存
  hive_flutter: ^1.1.0
```

---

## 七、API 设计

### 新增接口

```
# 文件上传
POST /v1/upload
Request: multipart/form-data
Response: { url, thumbnail? }

# 消息撤回
PATCH /v1/messages/:id
Request: { action: 'recall' }
Response: { message: 'recalled' }

# 消息删除
DELETE /v1/messages/:id
Response: { message: 'deleted' }

# 会话更新
PATCH /v1/conversations/:id
Request: { pinned?: bool, muted?: bool }
Response: { message: 'updated' }

# 会话删除
DELETE /v1/conversations/:id
Response: { message: 'deleted' }

# 话题建议
GET /v1/topics/suggestions?conversation_id=xxx
Response: { topics: [{ title, subtitle }] }

# 用户搜索（添加好友）
GET /v1/users/search?q=手机号或用户ID
Response: { users: [{ id, nickname, avatar }] }

# 发送好友申请
POST /v1/friends/request
Request: { friend_id: 'uuid', message?: '我是xxx' }
Response: { request_id, status: 'pending' }

# 获取好友申请列表
GET /v1/friends/requests
Response: { requests: [{ id, user, message, created_at }] }

# 接受好友申请
POST /v1/friends/requests/:id/accept
Response: { friendship_id, status: 'accepted' }

# 拒绝好友申请
POST /v1/friends/requests/:id/reject
Response: { message: 'rejected' }

# 获取好友列表
GET /v1/friends
Response: { friends: [{ id, user, alias, created_at }] }

# 删除好友
DELETE /v1/friends/:id
Response: { message: 'deleted' }

# 设置好友备注
PATCH /v1/friends/:id
Request: { alias?: '备注名' }
Response: { message: 'updated' }

# 创建群聊
POST /v1/groups
Request: { name: '群名称', member_ids: ['uuid1', 'uuid2'] }
Response: { group_id, conversation_id }

# 获取群成员
GET /v1/groups/:id/members
Response: { members: [{ user_id, nickname, role, joined_at }] }

# 邀请成员
POST /v1/groups/:id/members
Request: { user_ids: ['uuid1', 'uuid2'] }
Response: { message: 'invited' }

# 移除成员（群主/管理员）
DELETE /v1/groups/:id/members/:uid
Response: { message: 'removed' }

# 退出群聊
POST /v1/groups/:id/leave
Response: { message: 'left' }

# 解散群聊（群主）
DELETE /v1/groups/:id
Response: { message: 'dissolved' }
```

---

## 八、开发顺序建议

1. **优先级 P0（必须）：**
   - 消息状态显示与重试
   - 会话置顶/删除
   - 历史消息加载

2. **优先级 P1（重要）：**
   - 图片消息
   - 消息长按操作
   - 搜索会话

3. **优先级 P2（增强）：**
   - 语音消息
   - 视频消息
   - 消息引用回复
   - 话题灵感

4. **优先级 P3（锦上添花）：**
   - 表情选择器
   - 消息转发
   - 分身日报详情
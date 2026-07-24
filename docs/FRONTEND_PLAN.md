# AIMessage Flutter 前端开发计划

## 项目现状分析

### ✅ 已完成（基础架构）

| 模块 | 文件 | 行数 | 状态 |
|------|------|------|------|
| 项目配置 | pubspec.yaml | 71 | ✅ 完成 |
| 路由 | app_router.dart | 181 | ✅ 基础完成 |
| 认证状态 | auth_state.dart | 180 | ✅ 完成 |
| WebSocket | websocket_manager.dart | 214 | ✅ 完成 |
| API客户端 | api_client.dart | - | ✅ 基础完成 |
| 认证Repository | auth_repository.dart | - | ✅ 完成 |

**总计**: ~833 行代码

### 🚧 待完成

#### 1. 页面开发（优先级排序）

| 页面 | 路由 | 优先级 | 预计工作量 |
|------|------|--------|------------|
| 会话列表 | /home | P0 | 2天 |
| 聊天页面 | /chat/:id | P0 | 3天 |
| 登录页面 | /login | P0 | 1天（已部分完成）|
| 分身列表 | /agents | P1 | 2天 |
| 分身详情 | /agents/:id | P1 | 2天 |
| 轻友圈 | /moments | P2 | 3天 |
| 关系健康 | /relationships | P2 | 2天 |
| 设置页面 | /settings | P3 | 1天 |

#### 2. 数据层开发

| 模块 | 技术 | 优先级 | 预计工作量 |
|------|------|--------|------------|
| 本地数据库 | Drift | P0 | 2天 |
| 消息缓存 | Drift + Provider | P0 | 1天 |
| 用户缓存 | SharedPreferences | P1 | 0.5天 |
| 离线支持 | 本地数据库 | P2 | 2天 |

---

## 详细开发计划

### Phase 1: 核心通信闭环（1周）

**目标**: 完成"登录 → 会话列表 → 聊天"最小可用流程

#### 1.1 登录页面完善（已完成 80%）

**文件**: `lib/features/auth/pages/login_page.dart`

**待补充**:
- [x] 手机号输入框
- [x] 验证码发送按钮
- [x] 验证码输入框
- [x] 登录按钮
- [ ] 错误提示优化
- [ ] 加载状态处理
- [ ] 跳转到主页

**代码示例**:
```dart
// 已有的登录逻辑
await ref.read(authStateProvider.notifier).login(
  phone: phoneController.text,
  code: codeController.text,
);

// 需要补充的跳转逻辑
if (ref.read(isAuthenticatedProvider)) {
  context.go('/home');
}
```

#### 1.2 会话列表页面（核心）

**文件**: `lib/features/chat/pages/home_page.dart`

**功能清单**:
- [ ] 会话列表展示
- [ ] 最后一条消息预览
- [ ] 未读消息数量
- [ ] 搜索会话
- [ ] 点击进入聊天
- [ ] 长按会话菜单（删除、置顶、静音）
- [ ] 下拉刷新
- [ ] WebSocket 连接状态指示

**数据模型**:
```dart
class Conversation {
  final String id;
  final String type; // direct, group
  final String mode; // human, hosted, paused
  final String? name;
  final String? avatar;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final DateTime updatedAt;
}
```

**Provider**:
```dart
final conversationsProvider = FutureProvider<List<Conversation>>((ref) async {
  final apiClient = ApiClient.instance;
  final response = await apiClient.get('/v1/conversations');
  return (response.data['data'] as List)
      .map((e) => Conversation.fromJson(e))
      .toList();
});
```

**UI 结构**:
```dart
class HomePage extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversations = ref.watch(conversationsProvider);
    final wsStatus = ref.watch(wsStatusProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('消息'),
        actions: [
          // 连接状态指示
          IconButton(
            icon: Icon(_getWsIcon(wsStatus)),
            onPressed: () {},
          ),
          // 新建会话
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _createConversation(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(conversationsProvider),
        child: conversations.when(
          data: (data) => _buildConversationList(context, ref, data),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => _buildError(err),
        ),
      ),
    );
  }
}
```

#### 1.3 聊天页面（核心）

**文件**: `lib/features/chat/pages/chat_page.dart`

**功能清单**:
- [ ] 消息列表展示
- [ ] 消息气泡（用户/对方/AI）
- [ ] 消息时间戳
- [ ] 消息状态（发送中、已发送、已读）
- [ ] 输入框
- [ ] 发送按钮
- [ ] WebSocket 实时接收
- [ ] 图片/语音消息支持（后续）
- [ ] 消息加载更多（分页）
- [ ] 会话信息顶部显示

**数据模型**:
```dart
class Message {
  final String id;
  final String conversationId;
  final int seq;
  final String senderType; // human, agent
  final String? senderUid;
  final String? agentId;
  final MessageBody body;
  final DateTime createdAt;
}

class MessageBody {
  final String type; // text, image, video, card
  final String? content;
  final String? url;
  // ...
}
```

**Provider**:
```dart
final messagesProvider = StateNotifierProvider.family<MessagesNotifier, 
    AsyncValue<List<Message>>, String>((ref, conversationId) {
  return MessagesNotifier(conversationId);
});

class MessagesNotifier extends StateNotifier<AsyncValue<List<Message>>> {
  final String conversationId;
  late final StreamSubscription _wsSubscription;
  
  MessagesNotifier(this.conversationId) : super(const AsyncValue.loading()) {
    _loadMessages();
    _subscribeToWebSocket();
  }
  
  Future<void> _loadMessages() async {
    final response = await ApiClient.instance.get(
      '/v1/conversations/$conversationId/messages?limit=50',
    );
    final messages = (response.data['data'] as List)
        .map((e) => Message.fromJson(e))
        .toList();
    state = AsyncValue.data(messages);
  }
  
  void _subscribeToWebSocket() {
    final ws = WebSocketManager.instance;
    _wsSubscription = ws.messageStream.listen((data) {
      if (data['conversation_id'] == conversationId && 
          data['type'] == 'message') {
        final newMsg = Message.fromJson(data);
        state = AsyncValue.data([...state.value ?? [], newMsg]);
      }
    });
  }
  
  Future<void> sendMessage(String content) async {
    final clientMsgId = DateTime.now().millisecondsSinceEpoch.toString();
    WebSocketManager.instance.sendTextMessage(
      conversationId: conversationId,
      content: content,
      clientMsgId: clientMsgId,
    );
  }
  
  @override
  void dispose() {
    _wsSubscription.cancel();
    super.dispose();
  }
}
```

**UI 结构**:
```dart
class ChatPage extends ConsumerStatefulWidget {
  final String conversationId;
  
  const ChatPage({super.key, required this.conversationId});
  
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  
  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(messagesProvider(widget.conversationId));
    
    return Scaffold(
      appBar: AppBar(
        title: _buildConversationInfo(),
        actions: [
          IconButton(icon: const Icon(Icons.info), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          // 消息列表
          Expanded(
            child: messages.when(
              data: (data) => _buildMessageList(data),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ),
          // 输入区域
          _buildInputArea(),
        ],
      ),
    );
  }
  
  Widget _buildMessageList(List<Message> messages) {
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[messages.length - 1 - index];
        return _buildMessageBubble(msg);
      },
    );
  }
  
  Widget _buildMessageBubble(Message msg) {
    final isMe = msg.senderType == 'human';
    
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMe ? Colors.blue[100] : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.body.type == 'text')
              Text(msg.body.content ?? ''),
            // 其他消息类型
          ],
        ),
      ),
    );
  }
  
  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: '输入消息...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: () => _sendMessage(),
          ),
        ],
      ),
    );
  }
  
  void _sendMessage() {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;
    
    ref.read(messagesProvider(widget.conversationId).notifier)
        .sendMessage(content);
    _messageController.clear();
  }
}
```

---

### Phase 2: 分身管理（1周）

#### 2.1 分身列表页面

**文件**: `lib/features/agents/pages/agents_page.dart`

**功能清单**:
- [ ] 分身列表展示
- [ ] 分身状态（活跃/暂停）
- [ ] 创建新分身按钮
- [ ] 点击进入详情
- [ ] 长按菜单（编辑、删除）

#### 2.2 分身详情/创建页面

**文件**: `lib/features/agents/pages/agent_detail_page.dart`（新建）

**功能清单**:
- [ ] 分身名称、头像
- [ ] 人设 Prompt 编辑
- [ ] 托管规则配置
- [ ] 自主级别选择（L1/L2/L3）
- [ ] 供应商绑定
- [ ] 保存/更新

---

### Phase 3: 轻友圈和关系（1.5周）

#### 3.1 轻友圈页面

**文件**: `lib/features/moments/pages/moments_page.dart`

**功能清单**:
- [ ] Feed 流展示
- [ ] 图片轮播
- [ ] 点赞、评论
- [ ] 发布动态
- [ ] AI 辅助发布

#### 3.2 关系健康页面

**文件**: `lib/features/relationships/pages/health_page.dart`

**功能清单**:
- [ ] 关系列表
- [ ] 健康分数展示
- [ ] 维护建议
- [ ] 社交日历

---

### Phase 4: 数据层完善（1周）

#### 4.1 Drift 本地数据库

**文件**: `lib/core/database/database.dart`（新建）

**表结构**:
```dart
@DriftDatabase(tables: [
  Conversations,
  Messages,
  Agents,
  Users,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  
  @override
  int get schemaVersion => 1;
}

@DataClassName('Conversation')
class Conversations extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get mode => text().withDefault(const Text('human'))();
  TextColumn get name => text().nullable()();
  TextColumn get avatar => text().nullable()();
  TextColumn get lastMessage => text().nullable()();
  DateTimeColumn get lastMessageTime => dateTime().nullable()();
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Message')
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get conversationId => text()();
  IntColumn get seq => integer()();
  TextColumn get senderType => text()();
  TextColumn get senderUid => text().nullable()();
  TextColumn get agentId => text().nullable()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  
  @override
  Set<Column> get primaryKey => {id};
}
```

#### 4.2 消息同步策略

**离线支持**:
```dart
class MessageSyncService {
  // 发送消息时，先存本地，再发 WebSocket
  Future<void> sendMessage(String convId, String content) async {
    final msgId = uuid.v4();
    final msg = Message(
      id: msgId,
      conversationId: convId,
      body: jsonEncode({'type': 'text', 'content': content}),
      status: 'sending',
      createdAt: DateTime.now(),
    );
    
    // 1. 存入本地数据库
    await db.insertMessage(msg);
    
    // 2. 发送 WebSocket
    WebSocketManager.instance.sendTextMessage(
      conversationId: convId,
      content: content,
      clientMsgId: msgId,
    );
    
    // 3. 收到 ack 后更新状态
    // WebSocket 监听 message_ack 消息
  }
}
```

---

## 开发优先级

### 🔴 P0 - 必须立即完成（核心功能）

1. **会话列表页面** - 2天
2. **聊天页面** - 3天
3. **消息实时收发** - 1天（WebSocket 已完成，需集成）
4. **登录流程完善** - 0.5天

**总计**: 6.5天

### 🟡 P1 - 重要功能（1-2周）

1. **分身列表和详情** - 4天
2. **本地数据库** - 2天
3. **消息缓存** - 1天

**总计**: 7天

### 🟢 P2 - 次要功能（2-3周）

1. **轻友圈** - 3天
2. **关系健康** - 2天
3. **设置页面** - 1天
4. **离线支持** - 2天

**总计**: 8天

---

## 技术栈和工具

### 已集成依赖

| 依赖 | 版本 | 用途 |
|------|------|------|
| flutter_riverpod | ^2.4.9 | 状态管理 |
| go_router | ^13.0.0 | 路由 |
| dio | ^5.4.0 | HTTP 客户端 |
| web_socket_channel | ^2.4.0 | WebSocket |
| drift | ^2.14.0 | 本地数据库 |
| flutter_secure_storage | ^9.0.0 | 安全存储 |

### 推荐补充依赖

```yaml
dependencies:
  # UI 组件
  flutter_slidable: ^3.0.0  # 会话列表滑动菜单
  photo_view: ^0.14.0       # 图片查看
  flutter_markdown: ^0.6.14 # Markdown 渲染（消息）
  
  # 工具
  timeago: ^3.6.0           # 时间格式化（"刚刚"、"5分钟前"）
  uuid: ^4.3.1              # 消息 ID 生成
  image_picker: ^1.0.7      # 图片选择
```

---

## 文件结构规划

```
lib/
├── core/
│   ├── database/
│   │   ├── database.dart           # Drift 数据库
│   │   ├── tables/
│   │   │   ├── conversations.dart
│   │   │   ├── messages.dart
│   │   │   └── agents.dart
│   │   └── dao/
│   │       ├── messages_dao.dart
│   │       └── conversations_dao.dart
│   ├── network/
│   │   ├── api_client.dart         # ✅ 已完成
│   │   ├── auth_repository.dart    # ✅ 已完成
│   │   ├── websocket_manager.dart  # ✅ 已完成
│   │   ├── conversations_repository.dart  # 新增
│   │   ├── messages_repository.dart       # 新增
│   │   └── agents_repository.dart         # 新增
│   ├── state/
│   │   ├── auth_state.dart         # ✅ 已完成
│   │   ├── chat_state.dart         # 🚧 待完善
│   │   ├── agents_state.dart       # 新增
│   │   └── moments_state.dart      # 新增
│   └── router/
│       └── app_router.dart         # ✅ 已完成
│
├── features/
│   ├── auth/
│   │   └── pages/
│   │       ├── login_page.dart     # ✅ 已完成 80%
│   │       └── register_page.dart  # 待完善
│   ├── chat/
│   │   ├── pages/
│   │   │   ├── home_page.dart      # 🚧 核心开发
│   │   │   └── chat_page.dart      # 🚧 核心开发
│   │   └── widgets/
│   │       ├── conversation_item.dart  # 新增
│   │       ├── message_bubble.dart      # 新增
│   │       └── message_input.dart       # 新增
│   ├── agents/
│   │   └── pages/
│   │       ├── agents_page.dart        # 🚧 待开发
│   │       └── agent_detail_page.dart  # 新增
│   ├── moments/
│   │   └── pages/
│   │       ├── moments_page.dart       # 🚧 待开发
│   │       └── moment_detail_page.dart # 新增
│   ├── relationships/
│   │   └── pages/
│   │       └── health_page.dart        # 🚧 待开发
│   └── settings/
│       └── pages/
│           └── settings_page.dart      # 🚧 待开发
│
├── shared/
│   ├── theme/
│   │   └── app_theme.dart          # ✅ 已完成
│   ├── widgets/
│   │   ├── loading_indicator.dart   # 新增
│   │   ├── error_widget.dart        # 新增
│   │   └── empty_state.dart         # 新增
│   └── utils/
│       ├── time_format.dart         # 新增
│       └── validators.dart          # 新增
│
└── main.dart                        # ✅ 已完成
```

---

## 开发建议

### 1. 使用 Flutter DevTools

```bash
flutter pub global activate devtools
flutter pub global run devtools
```

### 2. 代码生成

```bash
# Drift 数据库生成
flutter pub run build_runner build

# Riverpod 代码生成
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. 测试策略

- 单元测试：Provider、Repository
- Widget 测试：关键页面
- 集成测试：登录 → 聊天流程

### 4. 性能优化

- 使用 `const` 构造函数
- 避免不必要的 rebuild（Provider 细分）
- 图片缓存（cached_network_image）
- 消息列表虚拟化（ListView.builder）

---

## 下一步行动

**立即开始（本周）**:

1. **完善会话列表页面** (`home_page.dart`)
   - 连接后端 API
   - 实现 WebSocket 消息监听
   - UI 完成

2. **开发聊天页面** (`chat_page.dart`)
   - 消息列表
   - 输入发送
   - WebSocket 实时接收

3. **集成测试**
   - 登录流程
   - 会话列表加载
   - 发送消息
   - 实时接收消息

**预计本周完成核心聊天闭环**，可以演示基本的 IM 功能。
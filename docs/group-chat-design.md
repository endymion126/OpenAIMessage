# 群聊功能开发方案

## 一、需求概述

### 功能需求
1. **创建群聊**
   - 选择好友创建群聊
   - 设置群名称（可选）
   - 设置群头像（可选）

2. **群聊功能**
   - 发送/接收消息
   - 查看群成员
   - 添加/移除成员（群主）
   - 修改群名称（群主）
   - 退出群聊
   - 解散群聊（群主）

### 非功能需求
- 对现有私聊功能零影响
- 代码改动最小化
- 复用现有架构和组件

---

## 二、现有系统分析

### 数据库表

#### conversations 表
```sql
CREATE TABLE conversations (
    id UUID PRIMARY KEY,
    type VARCHAR(20) NOT NULL,  -- 'direct' 或 'group'
    mode VARCHAR(20) NOT NULL,  -- 'human' 或 'agent'
    host_agent_id UUID,         -- 群主（新增）
    state VARCHAR(20),
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);
```

#### conversation_participants 表
```sql
CREATE TABLE conversation_participants (
    id UUID PRIMARY KEY,
    conversation_id UUID,
    user_id UUID,
    agent_id UUID,
    last_read_seq BIGINT,
    muted BOOLEAN,
    created_at TIMESTAMPTZ
);
```

### 已有功能
- 私聊会话（type = 'direct'）
- WebSocket 消息广播
- 会话列表
- 消息列表

---

## 三、设计方案

### 3.1 数据库设计

#### 3.1.1 新增群聊相关字段

**conversations 表（已有字段复用）**
```sql
-- type = 'group' 表示群聊
-- host_agent_id 存储群主用户ID（复用现有字段）
-- 新增群聊元数据
ALTER TABLE conversations ADD COLUMN IF NOT EXISTS name VARCHAR(100);      -- 群名称
ALTER TABLE conversations ADD COLUMN IF NOT EXISTS avatar VARCHAR(500);    -- 群头像URL
ALTER TABLE conversations ADD COLUMN IF NOT EXISTS owner_id UUID;          -- 群主ID（明确字段）
```

**conversation_participants 表（已有字段复用）**
```sql
-- 新增角色字段
ALTER TABLE conversation_participants ADD COLUMN IF NOT EXISTS role VARCHAR(20) DEFAULT 'member'; -- 'owner', 'admin', 'member'
ALTER TABLE conversation_participants ADD COLUMN IF NOT EXISTS nickname VARCHAR(50);  -- 群内昵称
```

#### 3.1.2 数据迁移

```sql
-- 为现有私聊会话设置默认值
UPDATE conversations 
SET name = NULL, avatar = NULL 
WHERE type = 'direct';

-- 为现有参与者设置默认角色
UPDATE conversation_participants 
SET role = 'member' 
WHERE role IS NULL;
```

---

### 3.2 后端 API 设计

#### 3.2.1 创建群聊

```
POST /v1/conversations/group
Request:
{
  "name": "群名称",
  "avatar": "头像URL",
  "member_ids": ["user_id_1", "user_id_2", ...]
}

Response:
{
  "id": "conversation_id",
  "name": "群名称",
  "avatar": "头像URL",
  "type": "group",
  "owner_id": "owner_user_id",
  "members": [
    {"id": "user_id", "nickname": "昵称", "role": "owner"}
  ],
  "created_at": "2024-01-01T00:00:00Z"
}
```

#### 3.2.2 获取群聊详情

```
GET /v1/conversations/:id
Response:
{
  "id": "conversation_id",
  "name": "群名称",
  "avatar": "头像URL",
  "type": "group",
  "owner_id": "owner_user_id",
  "members": [
    {"id": "user_id", "nickname": "昵称", "avatar": "头像", "role": "owner"}
  ],
  "member_count": 5,
  "created_at": "2024-01-01T00:00:00Z"
}
```

#### 3.2.3 更新群聊信息

```
PATCH /v1/conversations/:id
Request:
{
  "name": "新群名称",
  "avatar": "新头像URL"
}
```

#### 3.2.4 添加群成员

```
POST /v1/conversations/:id/members
Request:
{
  "user_ids": ["user_id_1", "user_id_2"]
}
```

#### 3.2.5 移除群成员

```
DELETE /v1/conversations/:id/members/:user_id
```

#### 3.2.6 退出群聊

```
POST /v1/conversations/:id/quit
```

#### 3.2.7 解散群聊

```
DELETE /v1/conversations/:id
（仅群主可调用）
```

---

### 3.3 前端设计

#### 3.3.1 新增页面

| 页面 | 路由 | 说明 |
|------|------|------|
| 创建群聊 | `/group/create` | 选择好友，设置群名称 |
| 群聊设置 | `/chat/:id/settings` | 群信息、成员管理 |
| 群成员列表 | `/chat/:id/members` | 查看所有成员 |

#### 3.3.2 复用现有组件

| 组件 | 复用情况 |
|------|----------|
| 会话列表 | 复用，根据 type 显示不同图标 |
| 聊天页面 | 复用，根据 type 显示不同标题 |
| 消息列表 | 完全复用 |
| 消息输入框 | 完全复用 |

#### 3.3.3 新增组件

| 组件 | 说明 |
|------|------|
| GroupInfoCard | 群聊信息卡片 |
| MemberList | 成员列表 |
| MemberAvatar | 成员头像（群聊显示多头像） |

---

### 3.4 WebSocket 消息设计

#### 3.4.1 群聊消息（复用现有格式）

```json
{
  "type": "message",
  "conversation_id": "xxx",
  "sender_type": "human",
  "sender_uid": "user_id",
  "sender_name": "用户昵称",
  "body": {"type": "text", "content": "消息内容"},
  "created_at": "2024-01-01T00:00:00Z"
}
```

#### 3.4.2 群成员变更通知（新增）

```json
{
  "type": "group_member_change",
  "conversation_id": "xxx",
  "action": "add" | "remove" | "quit",
  "user_id": "user_id",
  "operator_id": "operator_id",
  "created_at": "2024-01-01T00:00:00Z"
}
```

---

## 四、影响分析

### 4.1 零影响部分

| 功能模块 | 影响程度 | 说明 |
|----------|----------|------|
| 私聊会话 | 无影响 | 完全独立，复用代码 |
| 好友系统 | 无影响 | 独立功能 |
| 认证系统 | 无影响 | 独立功能 |
| WebSocket 连接 | 无影响 | 复用现有连接 |
| 消息格式 | 无影响 | 完全复用 |

### 4.2 最小影响部分

| 功能模块 | 影响程度 | 改动点 |
|----------|----------|--------|
| 会话列表 | 最小 | 显示群聊图标 |
| 聊天页面 | 最小 | 显示群名称 |
| 数据库 | 最小 | 新增字段，不修改现有数据 |

---

## 五、实施步骤

### 阶段一：数据库准备（0.5天）

1. 添加群聊相关字段
2. 编写数据迁移脚本
3. 测试数据兼容性

### 阶段二：后端开发（2天）

1. 创建群聊 API
2. 群成员管理 API
3. WebSocket 通知
4. 权限校验

### 阶段三：前端开发（2天）

1. 创建群聊页面
2. 群聊设置页面
3. 会话列表适配
4. 聊天页面适配

### 阶段四：测试与优化（1天）

1. 功能测试
2. 兼容性测试
3. 性能优化

---

## 六、技术细节

### 6.1 后端实现要点

#### 创建群聊流程
```
1. 校验用户登录状态
2. 校验好友关系（成员必须是好友）
3. 创建会话记录（type='group'）
4. 添加参与者记录
5. 设置群主角色
6. 返回群聊信息
```

#### 权限校验
```go
// 群主才能移除成员/解散群聊
func isGroupOwner(conversationID, userID string) bool {
    // 查询 owner_id == userID
}

// 群成员才能发送消息
func isGroupMember(conversationID, userID string) bool {
    // 查询参与者表
}
```

### 6.2 前端实现要点

#### 会话列表适配
```dart
Widget buildConversationItem(Conversation conv) {
  if (conv.type == 'direct') {
    // 私聊：显示对方头像和昵称
    return DirectConversationItem(conv);
  } else {
    // 群聊：显示群头像和群名称
    return GroupConversationItem(conv);
  }
}
```

#### 聊天页面适配
```dart
Widget buildChatHeader(Conversation conv) {
  if (conv.type == 'direct') {
    // 私聊：显示对方昵称
    return DirectChatHeader(conv);
  } else {
    // 群聊：显示群名称和成员数
    return GroupChatHeader(conv);
  }
}
```

---

## 七、测试计划

### 7.1 功能测试

| 测试项 | 预期结果 |
|--------|----------|
| 创建群聊 | 群聊立即显示在列表 |
| 发送消息 | 所有成员收到消息 |
| 添加成员 | 新成员收到通知 |
| 移除成员 | 被移除者无法收到消息 |
| 退出群聊 | 会话从列表消失 |
| 解散群聊 | 所有成员会话消失 |

### 7.2 兼容性测试

| 测试项 | 预期结果 |
|--------|----------|
| 私聊功能 | 完全正常 |
| 好友功能 | 完全正常 |
| 消息通知 | 完全正常 |

---

## 八、风险与应对

### 8.1 技术风险

| 风险 | 应对措施 |
|------|----------|
| 数据库迁移失败 | 先备份，分步迁移，可回滚 |
| WebSocket 不稳定 | 复用前台服务方案 |
| 性能下降 | 分页查询，缓存优化 |

### 8.2 业务风险

| 风险 | 应对措施 |
|------|----------|
| 群成员过多 | 限制最大成员数（200人） |
| 消息过多 | 分页加载，本地缓存 |
| 权限混乱 | 明确角色权限，UI提示 |

---

## 九、总结

### 优势
1. **零影响**：私聊功能完全不受影响
2. **复用度高**：80% 代码复用
3. **扩展性好**：支持后续功能扩展
4. **风险可控**：分阶段实施，可回滚

### 预估工作量
- 后端开发：2天
- 前端开发：2天
- 测试优化：1天
- **总计：5天**
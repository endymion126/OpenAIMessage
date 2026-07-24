# WebSocket 实现说明

## 功能概览

WebSocket 服务已完整实现，支持以下功能：

### 1. 连接管理
- JWT Token 认证（支持 header、query token、query user_id 三种方式）
- 连接池管理（Hub 模式）
- 心跳保活（30秒 ping/pong）
- 断线自动清理

### 2. 消息类型

| 类型 | 说明 | 方向 |
|------|------|------|
| `ping` | 心跳请求 | 客户端 → 服务端 |
| `pong` | 心跳响应 | 服务端 → 客户端 |
| `connected` | 连接成功通知 | 服务端 → 客户端 |
| `message` | 聊天消息 | 双向 |
| `message_ack` | 消息送达确认 | 服务端 → 客户端 |
| `read` | 已读回执 | 客户端 → 服务端 |
| `read_ack` | 已读确认 | 服务端 → 客户端 |
| `typing` | 正在输入状态 | 双向 |
| `error` | 错误消息 | 服务端 → 客户端 |

### 3. 消息流程

```
客户端                    服务端                    数据库
   |                        |                        |
   |--[连接 WS + Token]---->|                        |
   |                        |--[验证 Token]----------|
   |<-[connected]-----------|                        |
   |                        |                        |
   |--[message]------------>|                        |
   |                        |--[保存消息]----------->|
   |                        |--[获取序号]------------>|
   |<-[message_ack]---------|                        |
   |                        |--[广播给其他参与者]---->|
   |                        |                        |
```

### 4. 使用方式

#### 连接 WebSocket

```javascript
const ws = new WebSocket('ws://localhost:8080/ws?token=<jwt_token>');

ws.onopen = () => {
  // 发送心跳
  ws.send(JSON.stringify({ type: 'ping' }));
  
  // 发送消息
  ws.send(JSON.stringify({
    type: 'message',
    data: {
      conversation_id: '<conv_id>',
      content: 'Hello!',
      client_msg_id: 'client_123'
    }
  }));
};

ws.onmessage = (event) => {
  const msg = JSON.parse(event.data);
  console.log('Received:', msg);
};
```

#### 发送已读回执

```javascript
ws.send(JSON.stringify({
  type: 'read',
  data: {
    conversation_id: '<conv_id>',
    last_read_seq: 10
  }
}));
```

#### 发送输入状态

```javascript
ws.send(JSON.stringify({
  type: 'typing',
  data: {
    conversation_id: '<conv_id>',
    is_typing: true
  }
}));
```

### 5. 服务端 API

#### Hub 方法

```go
// 发送消息给指定用户
hub.SendToUser(userID string, message []byte) bool

// 广播消息给所有用户
hub.Broadcast(message []byte)

// 检查用户是否在线
hub.IsConnected(userID string) bool

// 获取在线用户列表
hub.GetOnlineUsers() []string
```

### 6. 配置参数

```yaml
# server/configs/config.yaml
websocket:
  read_buffer_size: 1024    # 读缓冲区
  write_buffer_size: 1024   # 写缓冲区
  ping_interval: 30s        # 心跳间隔
  pong_wait: 60s            # pong 超时
  max_message_size: 524288  # 最大消息大小 (512KB)
```

### 7. 测试方法

```bash
# 1. 启动服务
cd server && go run cmd/api-gateway/main.go

# 2. 获取 JWT Token
curl -X POST http://localhost:8080/v1/auth/send-code \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138000","purpose":"login"}'

curl -X POST http://localhost:8080/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138000","code":"<code>"}'

# 3. 使用 wscat 测试
wscat -c "ws://localhost:8080/ws?token=<jwt_token>"

# 4. 发送测试消息
> {"type":"ping"}
< {"type":"pong"}

> {"type":"message","data":{"conversation_id":"<conv_id>","content":"Hello","client_msg_id":"test_1"}}
< {"type":"message_ack","client_msg_id":"test_1","server_msg_id":"...","seq":1,"timestamp":...}
```

### 8. 注意事项

1. **认证方式**：优先使用 Authorization header，其次 query token，最后 query user_id
2. **消息持久化**：所有消息先保存到数据库，再广播给其他参与者
3. **广播范围**：消息只发送给同一会话的其他在线参与者
4. **序号管理**：每条消息有唯一递增序号，用于已读回执
5. **错误处理**：客户端错误返回 `error` 类型消息，不影响连接

### 9. 后续优化

- [ ] 消息重试机制
- [ ] 离线消息推送
- [ ] 消息加密传输
- [ ] 流量控制和限流
- [ ] 分布式 WebSocket（多实例广播）
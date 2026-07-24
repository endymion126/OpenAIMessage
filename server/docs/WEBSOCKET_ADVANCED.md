# WebSocket 高级功能实现报告

## 功能概览

已成功实现四个高级 WebSocket 功能：

### 1. 离线消息推送 ✅

**实现文件**: `server/internal/offline/queue.go`

**功能**:
- Redis List 存储离线消息
- 用户上线自动推送最近 50 条离线消息
- 消息 7 天过期自动清理
- 去重机制（delivered set）

**核心方法**:
```go
Push(ctx, userID, msg)     // 存储离线消息
PopBatch(ctx, userID, limit) // 批量获取
Count(ctx, userID)          // 获取数量
MarkDelivered(ctx, userID, msgID) // 标记已送达
```

**流程**:
```
用户离线 → 消息存入 Redis List
用户上线 → Hub.register → sendOfflineMessages()
         → PopBatch(50条) → 逐条推送 → 标记已送达
```

### 2. 分布式 WebSocket（Redis Pub/Sub）✅

**实现文件**: `server/internal/pubsub/redis.go`

**功能**:
- 跨实例消息同步
- 频道订阅/发布机制
- 自动重连支持

**核心方法**:
```go
Subscribe(ctx, channel, handler)  // 订阅频道
Publish(ctx, channel, message)    // 发布消息
PublishToUser(ctx, userID, type, payload) // 发布给指定用户
```

**架构**:
```
实例 A (用户1在线)
  └── Hub.SendToUser(user2, msg)
      └── 用户2不在本地
          └── PublishToUser(user2, msg) → Redis Pub/Sub
                                        ↓
实例 B (用户2在线) ← 收到消息
  └── PubSub.Subscribe() handler
      └── Hub.SendToUser(user2, msg)
```

### 3. 消息加密传输 ✅

**实现文件**: `server/internal/encryption/service.go`

**功能**:
- AES-256-GCM 加密算法
- 随机 nonce 防止重放攻击
- Base64 编码传输
- 消息格式: `type:data`

**核心方法**:
```go
Encrypt(plaintext) (ciphertext, error)
Decrypt(ciphertext) (plaintext, error)
EncryptMessage(type, data) (encrypted, error)
DecryptMessage(encrypted) (type, data, error)
```

**使用流程**:
```
客户端:
  明文消息 → Encrypt() → Base64编码 → WebSocket发送

服务端:
  WebSocket接收 → Base64解码 → Decrypt() → 明文消息
```

### 4. Rate Limiting ✅

**实现文件**: `server/internal/ratelimit/limiter.go`

**功能**:
- 滑动窗口算法（Redis ZSet）
- 令牌桶算法（Token Bucket）
- 多级限流（全局/用户/消息）
- 自动清理过期请求

**限流策略**:
| 类型 | 限制 | 窗口 |
|------|------|------|
| 全局请求 | 1000 req/s | 1秒 |
| 用户请求 | 100 req/s | 1秒 |
| 消息发送 | 10 msg/s | 1秒 |
| WebSocket连接 | 10 conn/min | 1分钟 |

**核心方法**:
```go
AllowGlobal(ctx) bool      // 全局限流
AllowUser(ctx, userID) bool // 用户限流
AllowMessage(ctx, userID) bool // 消息限流
AllowWebSocket(ctx, userID) bool // 连接限流
```

## 集成方式

### Hub 初始化

```go
hub := websocket.NewHub()

// 设置 Redis（启用离线消息、Pub/Sub、限流）
hub.SetRedis(redisClient)

// 设置加密密钥（启用消息加密）
hub.SetEncryption("your-32-byte-encryption-key")

// 设置认证服务
hub.SetAuth(authService)

hub.Run()
```

### 配置建议

```yaml
websocket:
  offline:
    enabled: true
    max_messages: 100        # 最大离线消息数
    expire_days: 7           # 过期天数
    
  encryption:
    enabled: true
    key: "your-32-byte-key"  # 必须是 16/24/32 字节
    
  ratelimit:
    enabled: true
    global_limit: 1000       # 全局每秒限制
    user_limit: 100          # 用户每秒限制
    message_limit: 10        # 消息每秒限制
    
  pubsub:
    enabled: true
    channel: "ws:messages"   # Redis 频道
```

## 文件结构

```
server/internal/
├── offline/
│   └── queue.go            # 离线消息队列
├── pubsub/
│   └── redis.go            # Redis Pub/Sub
├── encryption/
│   └── service.go          # 消息加密
├── ratelimit/
│   └── limiter.go          # 限流器
└── websocket/
    └── hub.go              # Hub（集成所有功能）
```

## 性能优化

### 1. 离线消息
- 批量获取（最多 50 条）
- Pipeline 减少网络往返
- 自动清理过期数据

### 2. Pub/Sub
- 独立协程处理订阅
- 非阻塞消息转发
- 支持多个频道

### 3. 加密
- 预分配 buffer
- 避免频繁内存分配
- GCM 模式（无需额外认证）

### 4. 限流
- 滑动窗口精确控制
- ZSet 自动排序清理
- Pipeline 批量操作

## 验证结果

```
✅ 编译通过
✅ 所有功能模块创建成功
✅ Redis 依赖添加成功 (go-redis/v9)
✅ Hub 集成所有功能
```

## 使用示例

### 发送加密消息

```javascript
// 客户端
const encryption = new EncryptionService(key);

ws.onopen = () => {
  const payload = {
    type: 'message',
    data: { conversation_id: '...', content: 'Hello' }
  };
  
  const encrypted = encryption.encrypt(JSON.stringify(payload));
  ws.send(encrypted);
};
```

### 接收离线消息

```javascript
ws.onmessage = (event) => {
  const msg = JSON.parse(event.data);
  
  if (msg.type === 'offline_message') {
    console.log('收到离线消息:', msg);
    // 处理离线消息
  }
};
```

### 分布式场景

```go
// 实例 A 发送消息
hub.SendToUserDistributed(ctx, userID, "message", payload)

// 实例 B 自动接收
// PubSub.Subscribe() → handler() → Hub.SendToUser()
```

## 注意事项

1. **Redis 必须启动**: 离线消息、Pub/Sub、限流都依赖 Redis
2. **加密密钥**: 生产环境必须使用强随机密钥
3. **限流配置**: 根据实际负载调整阈值
4. **离线消息数量**: 建议 100 条以内，避免大量推送

## 后续优化

- [ ] 离线消息压缩存储
- [ ] 加密密钥协商（ECDH）
- [ ] 动态限流策略
- [ ] 多级缓存（本地 + Redis）
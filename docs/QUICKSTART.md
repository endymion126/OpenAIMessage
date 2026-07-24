# 快速启动指南

## 后端服务

### 1. 启动数据库（如果未启动）
```bash
# PostgreSQL
psql -U aimessage -d aimessage_dev

# 或使用 Docker
docker run -d \
  --name aimessage-postgres \
  -e POSTGRES_USER=aimessage \
  -e POSTGRES_PASSWORD=aimessage123 \
  -e POSTGRES_DB=aimessage_dev \
  -p 5432:5432 \
  postgres:16
```

### 2. 启动 Redis（WebSocket 分布式）
```bash
docker run -d \
  --name aimessage-redis \
  -p 6379:6379 \
  redis:7-alpine
```

### 3. 启动后端
```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/server
./bin/api-gateway

# 或
make run
```

**验证**: http://localhost:8080/health

---

## 前端应用

### 1. 安装依赖（如果未安装）
```bash
cd /Users/endymionyang/Documents/Codex/AIMessage/client/mobile
flutter pub get
```

### 2. 生成代码（如果修改了模型）
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. 启动应用
```bash
flutter run

# 或指定设备
flutter run -d iPhone
flutter run -d chrome
```

---

## 端到端测试流程

### 1. 登录
- 打开应用（显示欢迎页）
- 输入手机号: 13800138000
- 点击"获取验证码"
- 后端返回: 验证码已发送
- 输入验证码: 123456（开发模式固定）
- 点击登录
- 跳转到会话列表

### 2. 会话列表
- 查看 AI 状态卡片
- 查看会话列表
- 点击会话进入聊天

### 3. 发送消息
- 在聊天页面输入文字
- 点击发送按钮
- 验证消息显示在列表
- 验证 WebSocket 连接状态

---

## 开发工具

### 后端日志
```bash
# 查看实时日志
tail -f /Users/endymionyang/Documents/Codex/AIMessage/server/logs/app.log
```

### 数据库查询
```bash
psql -U aimessage -d aimessage_dev

# 查看用户
SELECT * FROM users;

# 查看会话
SELECT * FROM conversations;

# 查看消息
SELECT * FROM messages ORDER BY created_at DESC LIMIT 10;
```

### WebSocket 测试
```bash
# 使用 wscat 连接
wscat -c "ws://localhost:8080/ws?token=YOUR_JWT_TOKEN"

# 发送消息
{"type":"message","action":"send","conversation_id":"xxx","body":{"type":"text","content":"hello"}}
```

---

## 常见问题

### Q: 后端启动失败？
A: 检查数据库连接和端口占用
```bash
lsof -i :8080  # 查看 8080 端口
lsof -i :5432  # 查看数据库端口
```

### Q: Flutter 启动失败？
A: 检查设备和依赖
```bash
flutter devices    # 查看可用设备
flutter doctor     # 检查环境
flutter clean      # 清理缓存
```

### Q: WebSocket 连接失败？
A: 检查 Token 和 URL
- Token 是否有效（未过期）
- URL 是否正确（ws://...）
- 后端是否启动

---

## API 端点

### 认证
- POST `/v1/auth/send-code` - 发送验证码
- POST `/v1/auth/login` - 登录
- POST `/v1/auth/refresh` - 刷新 Token

### 会话
- GET `/v1/conversations` - 会话列表
- GET `/v1/conversations/:id` - 会话详情
- POST `/v1/conversations` - 创建会话
- PATCH `/v1/conversations/:id` - 更新会话
- DELETE `/v1/conversations/:id` - 删除会话

### 消息
- GET `/v1/conversations/:id/messages` - 消息列表
- POST `/v1/conversations/:id/messages` - 发送消息

### WebSocket
- WS `/ws?token=xxx` - WebSocket 连接

---

## 环境变量

### 后端（.env 或环境变量）
```
DATABASE_URL=postgresql://aimessage:aimessage123@localhost:5432/aimessage_dev
REDIS_URL=redis://localhost:6379
JWT_SECRET=your-secret-key
PORT=8080
```

### 前端（编译时）
```
flutter build --dart-define=API_BASE_URL=http://localhost:8080
flutter build --dart-define=WS_URL=ws://localhost:8080/ws
```
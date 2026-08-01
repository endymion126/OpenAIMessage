# AIMessage

> AI-native instant messaging app where AI agents act as your avatars to handle conversations.

你好好生活，分身好好聊天。

## 项目状态

|| 模块 | 状态 | 说明 ||
|------|------|------|------|||
| UI 设计 | ✅ 完成 | 39 个屏幕原型 ||
| Flutter 客户端 | 🚧 进行中 | 骨架搭建完成 ||
| Go 服务端 | 🚧 进行中 | API 框架完成 ||
| 数据库 | ✅ 完成 | PostgreSQL + pgvector ||

## 演示视频

https://github.com/endymion126/AIMessage/raw/main/202608011302.mp4

> 体验AIMessage核心功能演示

## 技术栈

### 客户端 (Flutter)
- Flutter 3.x + Dart
- Riverpod (状态管理)
- GoRouter (路由)
- Drift (本地数据库)
- Dio (HTTP)
- WebSocket (实时通讯)

### 服务端 (Go)
- Go 1.22
- Gin (HTTP)
- Gorilla WebSocket
- PostgreSQL 16 + pgvector
- Redis 7
- NATS JetStream

## 快速开始

### 1. 克隆项目

```bash
git clone https://github.com/endymion126/AIMessage.git
cd AIMessage
```

### 2. 启动基础设施

```bash
# 启动 PostgreSQL + Redis + NATS
make docker-up

# 或者手动启动
docker compose -f scripts/dev/docker-compose.yaml up -d
```

### 3. 启动服务端

```bash
cd server
go mod download
go run cmd/api-gateway/main.go
```

### 4. 启动客户端

```bash
cd client/mobile
flutter pub get
flutter run
```

## 项目结构

```
AIMessage/
├── client/
│   └── mobile/           # Flutter 客户端
│       ├── lib/
│       │   ├── core/     # 核心模块
│       │   ├── features/ # 功能模块
│       │   └── shared/   # 共享组件
│       └── pubspec.yaml
├── server/
│   ├── cmd/              # 入口
│   ├── internal/         # 内部服务
│   ├── pkg/              # 公共包
│   └── configs/          # 配置
├── design/
│   └── screens/          # 39 个 UI 屏幕
└── docs/
    ├── PRD.md            # 产品需求文档
    ├── ARCHITECTURE.md   # 技术架构
    └── ROADMAP.md        # 开发路线图
```

## API 端点

### 认证
- `POST /v1/auth/send-code` - 发送验证码
- `POST /v1/auth/login` - 登录
- `POST /v1/auth/refresh` - 刷新 Token

### 用户
- `GET /v1/users/me` - 获取当前用户
- `PATCH /v1/users/me` - 更新用户信息

### 会话
- `GET /v1/conversations` - 会话列表
- `GET /v1/conversations/:id` - 会话详情
- `POST /v1/conversations/:id/messages` - 发送消息

### 分身
- `GET /v1/agents` - 分身列表
- `POST /v1/agents` - 创建分身
- `PUT /v1/agents/:id/hosting-rules` - 配置托管规则

### WebSocket
- `GET /ws?user_id=xxx` - WebSocket 连接

## 开发命令

```bash
make help          # 查看所有命令
make dev           # 启动服务端
make docker-up     # 启动 Docker 服务
make docker-down   # 停止 Docker 服务
make db-shell      # 进入数据库
make test          # 运行测试
make lint          # 代码检查
```

## 文档

- [产品需求文档 (PRD)](docs/PRD.md)
- [技术架构文档](docs/ARCHITECTURE.md)
- [开发路线图](docs/ROADMAP.md)
- [UI 设计画廊](design/index.html)

## License

MIT License
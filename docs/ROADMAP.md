# AIMessage 开发路线图

## 项目状态

- **UI 设计**: 已完成 (39 屏幕原型)
- **Flutter 客户端**: 骨架搭建中
- **Go 服务端**: 骨架搭建中

---

## 阶段一：MVP 核心功能 (3-4个月)

### Sprint 1-2: 基础架构 (2周)

| 任务 | 负责人 | 状态 |
|------|--------|------|
| Flutter项目初始化 | - | ✅ 骨架完成 |
| 状态管理搭建 (Riverpod) | - | 待开始 |
| 路由配置 (go_router) | - | ✅ 基础完成 |
| API客户端封装 | - | ✅ 基础完成 |
| WebSocket管理器 | - | ✅ 基础完成 |
| 本地数据库 (Drift) | - | 待开始 |
| Go服务端骨架 | - | ✅ 基础完成 |
| 数据库表结构 | - | 待开始 |

### Sprint 3-4: 用户系统 (2周)

- [ ] 手机号登录
- [ ] 验证码发送/验证
- [ ] JWT认证
- [ ] 用户资料管理
- [ ] Token刷新机制

### Sprint 5-8: IM核心 (4周)

- [ ] WebSocket长连接
- [ ] 消息发送/接收
- [ ] 消息本地存储
- [ ] 会话列表
- [ ] 聊天页面
- [ ] 已读回执
- [ ] 多端同步

### Sprint 9-11: 分身管理 (3周)

- [ ] 创建分身
- [ ] 分身列表/详情
- [ ] 人设配置
- [ ] 托管规则配置
- [ ] 按联系人分配

### Sprint 12-13: BYOK配置 (2周)

- [ ] 供应商管理
- [ ] Key录入/验证
- [ ] 模型路由配置
- [ ] 用量统计

### Sprint 14-17: AI托管引擎 (4周)

- [ ] Agent引擎服务
- [ ] 消息事件消费
- [ ] 上下文组装
- [ ] LLM网关调用
- [ ] 安全护栏
- [ ] L1/L2/L3自主级别
- [ ] 接管简报生成

---

## 阶段二：社交功能 (2-3个月)

### 轻友圈

- [ ] Feed流
- [ ] 发布动态
- [ ] 点赞/评论
- [ ] 相册分析
- [ ] 草稿生成
- [ ] 自动互动

### 群聊

- [ ] 群组管理
- [ ] 群托管
- [ ] 群消息摘要
- [ ] 关键词守望

### 关系经营

- [ ] 健康分计算
- [ ] 维护建议
- [ ] 社交日历
- [ ] 生日管家

---

## 阶段三：深度功能 (2-3个月)

- [ ] 记忆服务 (向量检索)
- [ ] 记忆博物馆
- [ ] 年度报告
- [ ] 私密会话 (E2EE)
- [ ] 分身市场

---

## 技术债务 & 优化

- [ ] 单元测试覆盖
- [ ] 性能优化
- [ ] 离线模式
- [ ] 国际化
- [ ] 深色模式

---

## 开发环境要求

### Flutter

```bash
# 安装 Flutter
brew install flutter

# 验证安装
flutter doctor

# 获取依赖
cd client/mobile
flutter pub get

# 运行应用
flutter run
```

### Go 服务端

```bash
# 安装依赖
cd server
go mod download

# 运行服务
go run cmd/api-gateway/main.go
```

### 数据库

```bash
# 启动 PostgreSQL (Docker)
docker run -d --name aimessage-db \
  -e POSTGRES_PASSWORD=aimessage \
  -e POSTGRES_DB=aimessage \
  -p 5432:5432 \
  postgres:16

# 启动 Redis
docker run -d --name aimessage-redis \
  -p 6379:6379 \
  redis:7
```

---

## 目录结构

```
AIMessage/
├── client/
│   └── mobile/          # Flutter 客户端
│       ├── lib/
│       │   ├── core/    # 核心基础设施
│       │   ├── features/# 功能模块
│       │   └── shared/  # 共享组件
│       └── pubspec.yaml
├── server/
│   ├── cmd/             # 入口
│   ├── internal/        # 内部服务
│   └── pkg/             # 公共包
├── design/              # UI 设计
│   ├── screens/         # 39个屏幕原型
│   └── index.html       # 设计画廊
└── docs/                # 文档
    ├── PRD.md           # 产品需求
    └── ARCHITECTURE.md  # 技术架构
```

---

## 下一步行动

1. **安装 Flutter SDK** - `brew install flutter`
2. **初始化 Flutter 项目** - 将现有骨架转为正式项目
3. **实现登录流程** - 完成第一个完整功能闭环
4. **搭建后端数据库** - 创建用户表、会话表等
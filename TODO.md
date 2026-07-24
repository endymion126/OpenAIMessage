# AIMessage 开发待办清单

## 🔴 P0 - 立即处理（本周）

### Phase 1: 端到端验证

#### 后端启动验证
- [ ] 启动 PostgreSQL 数据库
- [ ] 启动 Redis 服务
- [ ] 启动后端 API 服务
- [ ] 验证 health 端点
- [ ] 验证认证流程（send-code → login）

#### 前端启动验证
- [ ] flutter pub get
- [ ] flutter run
- [ ] 验证欢迎页显示
- [ ] 验证登录流程
- [ ] 验证会话列表加载
- [ ] 验证聊天页面

#### WebSocket 验证
- [ ] WebSocket 连接成功
- [ ] 发送消息实时接收
- [ ] 离线消息推送
- [ ] 已读回执

#### Bug 记录
- [ ] 记录发现的问题
- [ ] 优先修复阻塞问题

---

## 🟡 P1 - 下周处理

### Phase 2: 核心页面完善

#### 分身管理
- [ ] 重写 agents_page.dart
- [ ] 创建 agent_detail_page.dart
- [ ] 实现分身列表
- [ ] 实现创建/编辑分身
- [ ] 实现托管规则配置

#### 设置页面
- [ ] 重写 settings_page.dart
- [ ] 用户信息展示
- [ ] 账号安全
- [ ] 隐私设置
- [ ] 通知设置

---

## 🟢 P2 - 后续处理

### Phase 3: 本地数据层

#### Drift 数据库
- [ ] 创建数据库 Schema
- [ ] 实现消息表
- [ ] 实现会话表
- [ ] 实现 DAO 层

#### 离线支持
- [ ] 本地消息缓存
- [ ] 离线发送队列
- [ ] 网络恢复同步

### Phase 4: 其他页面

#### 轻友圈
- [ ] 重写 moments_page.dart
- [ ] Feed 流展示
- [ ] 图片轮播
- [ ] 点赞评论

#### 关系健康
- [ ] 重写 health_page.dart
- [ ] 关系列表
- [ ] 健康分数
- [ ] 维护建议

---

## 📝 技术债务

### 代码质量
- [ ] 单元测试（后端）
- [ ] 单元测试（前端）
- [ ] 代码注释
- [ ] API 文档

### 安全审计
- [ ] Token 存储安全
- [ ] SQL 注入防护
- [ ] XSS 防护
- [ ] 敏感数据加密

### 性能优化
- [ ] 消息列表虚拟化
- [ ] 图片懒加载
- [ ] 防抖节流
- [ ] 内存泄漏检查

---

## 🎯 里程碑

### Week 1 ✅
- [x] 后端 API 全部实现
- [x] WebSocket 高级功能
- [x] 前端核心页面
- [x] 数据层集成

### Week 2（本周）
- [ ] 端到端验证通过
- [ ] 核心闭环可用

### Week 3
- [ ] 分身管理完成
- [ ] 设置页面完成

### Week 4
- [ ] 本地数据库完成
- [ ] 离线支持完成

### Week 5
- [ ] 轻友圈完成
- [ ] 关系健康完成

### Week 6
- [ ] 性能优化完成
- [ ] 部署准备完成

---

## 快速命令

```bash
# 后端
cd server && ./bin/api-gateway

# 前端
cd client/mobile && flutter run

# 测试
make test-server && flutter test

# 构建
make build-server && flutter build apk
```

---

## 重要链接

- 设计稿: `design/index.html`
- 后端文档: `server/README.md`
- 前端文档: `client/mobile/README.md`
- 开发计划: `docs/DEV_PLAN.md`
- 快速启动: `docs/QUICKSTART.md`

# AIMessage 开发计划

## 原型设计流程 vs 当前实现

### 原型设计流程（正确）
```
01-welcome.html（欢迎页）
    ↓ 点击"获取验证码"
02-create-agent.html（创建分身）
    ↓ 点击"下一步"
03-byok.html（配置大模型 BYOK）
    ↓ 点击"完成"
04-home.html（消息首页）
```

### 当前 Flutter 实现（缺失）
```
/welcome（欢迎页）
    ↓ 点击登录
/login（登录页）
    ↓ 登录成功
/home（直接跳转主界面）❌ 缺少引导流程
```

---

## Phase 1: 完善引导流程（Onboarding）

### 优先级：P0（最高）

### 1.1 创建验证码输入页面
**对应原型：** 01-welcome.html 的验证码输入部分  
**路由：** `/verify-phone`  
**功能：**
- 6位验证码输入框
- 60秒倒计时重新发送
- 验证码自动聚焦
- 输入完成后自动验证
- 验证成功跳转到 `/create-agent`

**文件：**
- `lib/features/auth/pages/verify_phone_page.dart`（新建）
- `lib/core/router/app_router.dart`（添加路由）

### 1.2 创建第一个分身引导页
**对应原型：** 02-create-agent.html  
**路由：** `/create-agent`  
**功能：**
- 人设模板选择（生活/商务/兴趣/自定义）
- 分身名称输入
- 语气风格选择（标签）
- 人设补充（可选）
- "学习我的聊天风格"开关
- 步骤进度指示器（3步）
- "上一步"/"下一步"按钮

**文件：**
- `lib/features/onboarding/pages/create_agent_page.dart`（新建）
- `lib/features/onboarding/widgets/agent_template_card.dart`（新建）
- `lib/features/onboarding/widgets/step_progress_indicator.dart`（新建）
- `lib/core/router/app_router.dart`（添加路由）

### 1.3 创建 BYOK 配置页面
**对应原型：** 03-byok.html  
**路由：** `/byok-config`  
**功能：**
- 供应商列表（DeepSeek/OpenAI/Anthropic/兼容接口）
- API Key 输入和验证
- 模型分配（对话/视觉/摘要）
- 钥匙串安全说明
- "完成，进入 AIMessage"按钮
- "先逛逛，使用平台体验额度"跳过链接

**文件：**
- `lib/features/onboarding/pages/byok_config_page.dart`（新建）
- `lib/features/onboarding/widgets/provider_card.dart`（新建）
- `lib/features/onboarding/widgets/model_assignment_row.dart`（新建）
- `lib/core/router/app_router.dart`（添加路由）

### 1.4 路由逻辑调整
**修改文件：** `lib/core/router/app_router.dart`  
**逻辑：**
```dart
// 重定向逻辑
redirect: (context, state) {
  final isAuthenticated = authState is AuthAuthenticated;
  final hasCompletedOnboarding = authState.hasCompletedOnboarding; // 新增
  
  // 未登录 → 欢迎页
  if (!isAuthenticated) return '/welcome';
  
  // 已登录但未完成引导 → 创建分身
  if (!hasCompletedOnboarding) return '/create-agent';
  
  // 已完成引导 → 首页
  return '/home';
}
```

### 1.5 用户状态扩展
**修改文件：** `lib/core/state/auth_state.dart`  
**新增字段：**
```dart
class AuthAuthenticated extends AuthState {
  final User user;
  final bool hasCompletedOnboarding; // 新增：是否完成引导
  final bool hasConfiguredProvider;  // 新增：是否配置了大模型
  // ...
}
```

---

## Phase 2: 主界面完善（已有部分实现）

### 优先级：P1

### 2.1 消息首页
**对应原型：** 04-home.html  
**状态：** ✅ 已实现基础版  
**待完善：**
- AI 状态卡片（"3 个分身正在为你工作"）
- 托管标识（绿色印章）
- "分身已处理"分区
- 群组消息 AI 摘要标识

### 2.2 聊天页面
**对应原型：** 05-chat.html / 06-chat-hosted.html  
**状态：** ✅ 已实现基础版  
**待完善：**
- 本人模式 vs 托管模式切换
- 印章消息标识
- 接管简报入口
- AI 建议条（副驾驶模式）

### 2.3 我的分身页面
**对应原型：** 10-agents.html  
**状态：** ⚠️ 基础框架已有，待完善  
**功能：**
- 分身列表卡片
- 工作状态（托管中/空闲）
- 编辑入口
- "创建新分身"按钮
- 分身市场入口

---

## Phase 3: 核心功能开发

### 优先级：P1

### 3.1 分身创建与编辑 API
**对应 PRD：** §4.1.3, §4.1.4  
**后端 API：**
- `POST /api/v1/agents` - 创建分身
- `PUT /api/v1/agents/:id` - 编辑分身
- `GET /api/v1/agents` - 分身列表
- `GET /api/v1/agents/:id` - 分身详情

**Flutter 实现：**
- `lib/core/network/agent_repository.dart`（新建）
- `lib/core/state/agent_state.dart`（新建）

### 3.2 大模型供应商配置 API
**对应 PRD：** §4.2.1, §4.2.2, §4.2.4  
**后端 API：**
- `POST /api/v1/providers` - 添加供应商 Key
- `GET /api/v1/providers` - 供应商列表
- `DELETE /api/v1/providers/:id` - 吊销 Key
- `POST /api/v1/providers/:id/verify` - 验证 Key

**Flutter 实现：**
- `lib/core/network/provider_repository.dart`（新建）
- `lib/core/state/provider_state.dart`（新建）

### 3.3 WebSocket 消息通道
**对应 PRD：** §4.3.2  
**状态：** ✅ 后端已实现，Flutter 待集成  
**功能：**
- 实时消息推送
- 在线状态
- 输入中提示
- 已读回执

---

## Phase 4: 关键缺失页面

### 优先级：P1

### 4.1 接管简报页面
**对应原型：** 07-briefing.html  
**路由：** `/takeover-briefing/:conversationId`  
**功能：**
- 对话摘要
- 关键事实/承诺/待办
- 对方情绪曲线
- 3 个继续话题建议

### 4.2 关系资产页面
**对应原型：** 18-health.html  
**状态：** ✅ 已实现基础版  
**待完善：**
- 健康分计算逻辑
- 维护建议
- 社交日历入口

### 4.3 轻友圈页面
**对应原型：** 14-moments.html  
**状态：** ⚠️ 基础框架已有，待完善  
**功能：**
- Feed 流
- AI 互动标识
- 草稿入口
- 活动卡片

---

## Phase 5: 增长与留存功能

### 优先级：P2

### 5.1 记忆博物馆
**对应原型：** 21-museum.html  
**对应 PRD：** §4.10.1  

### 5.2 年度社交报告
**对应原型：** 22-yearly-report.html  
**对应 PRD：** §4.10.2  

### 5.3 冲突调解
**对应原型：** 24-conflict.html  
**对应 PRD：** §4.8.8  

---

## 开发顺序建议

### 第一周：Phase 1（引导流程）
1. 创建验证码输入页面
2. 创建分身引导页面
3. 创建 BYOK 配置页面
4. 调整路由逻辑
5. 扩展用户状态

### 第二周：Phase 3（核心 API）
1. 分身 CRUD API
2. 供应商配置 API
3. Flutter Repository 和 State 集成

### 第三周：Phase 4（关键页面）
1. 接管简报
2. 关系健康分计算
3. 轻友圈 Feed 流

### 第四周：Phase 2（主界面完善）
1. AI 状态卡片
2. 托管标识
3. 印章消息
4. 副驾驶模式

---

## 设计系统对照表

### 颜色系统（温暖色调）
```dart
// lib/shared/theme/app_theme.dart
- cream: #FDF8F3（奶油纸背景）
- ink: #2D2016（暖墨文字）
- cinnabar: #D4483A（朱红印章）
- pine: #D4944A（琥珀 AI）
- gold: #E8A050（金·记忆）
- coral: #E88B6B（珊瑚）
- persimmon: #E86A3C（柿子橙）
```

### 字体系统
```dart
- serif: Noto Serif SC（宋体标题）
- sans: Noto Sans SC（正文）
- num: Fraunces Italic（数字）
- hand: Ma Shan Zheng（手写装饰）
```

### 设计原则
1. **印章即标识** - AI 身份一眼可辨
2. **暖墨/琥珀双色** - 语义贯穿全局
3. **手账感** - 奶油纸、竖排、留白
4. **可审计** - 每条 AI 行为有据可查

---

## 原型文件位置

```
/Users/endymionyang/Documents/Codex/AIMessage/design/screens/
├── 01-welcome.html          # 欢迎页
├── 02-create-agent.html     # 创建分身 ← 当前缺失
├── 03-byok.html             # 配置大模型 ← 当前缺失
├── 04-home.html             # 消息首页
├── 05-chat.html             # 聊天本人模式
├── 06-chat-hosted.html      # 聊天托管模式
├── 07-briefing.html         # 接管简报 ← 当前缺失
├── 08-copilot.html          # 副驾驶模式 ← 当前缺失
└── ...
```

**预览：** 浏览器打开 `/Users/endymionyang/Documents/Codex/AIMessage/design/index.html`

---

## 验证清单

### Phase 1 完成标准
- [ ] 验证码输入页面可正常输入和验证
- [ ] 验证成功后跳转到创建分身页面
- [ ] 分身模板可选择（生活/商务/兴趣/自定义）
- [ ] 分身名称和语气可配置
- [ ] "下一步"跳转到 BYOK 配置
- [ ] 供应商可添加和验证 Key
- [ ] 模型可分配（对话/视觉/摘要）
- [ ] "完成"跳转到消息首页
- [ ] 首次登录用户自动进入引导流程
- [ ] 已完成引导的用户直接进入首页

---

## 注意事项

1. **严格按照原型设计实现** - 用户强调"严格按照设计页面来布局"
2. **温暖色调设计系统** - 使用奶油纸、暖墨、朱红、琥珀色系
3. **印章标识** - AI 消息必须带朱红印章角标
4. **引导流程不可跳过** - 新用户必须完成分身创建和模型配置
5. **平台体验额度** - BYOK 页面提供"先逛逛"选项，使用平台额度
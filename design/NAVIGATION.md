# AIMessage UI 页面导航关系图

## 总览：28 个屏幕

---

## 一、主要导航流

```
┌─────────────────────────────────────────────────────────────────┐
│                        底部 TabBar 导航                          │
├─────────┬─────────┬─────────┬─────────┬─────────────────────────┤
│  消息   │  关系   │  轻友圈 │  分身   │       我的              │
│ 04-home │18-health│14-moments│10-agents│    26-settings         │
└────┬────┴────┬────┴────┬────┴────┬────┴──────────┬──────────────┘
     │         │         │         │               │
     ▼         ▼         ▼         ▼               ▼
   聊天      日历      草稿      分身编辑        供应商
 05-chat   19-calendar 15-draft  11-agent-edit   12-providers
     │                     │                        │
     ▼                     ▼                        ▼
 托管模式              审核队列                   用量
06-chat-hosted       16-review                13-usage
     │                     │
     ▼                     ▼
 简报/调解             活动
07-briefing          17-activity
24-conflict
     │
     ▼
 私密会话
25-private-chat
```

---

## 二、新功能页面入口

### 24 · 冲突调解 (PRD §4.8.8)
**入口：**
- `06-chat-hosted.html` → 升级接管按钮 → `24-conflict.html`
- 当对话情绪恶化时自动触发

**返回：**
- 返回按钮 → `06-chat-hosted.html`
- 发送后 → `07-briefing.html` → `08-copilot.html`

---

### 25 · 私密会话 (PRD §4.7.3)
**入口：**
- 聊天页面菜单 → 切换私密模式
- 对方请求私密对话时

**特性：**
- E2EE 加密
- AI 分身禁用
- 独立的视觉风格（深色）

---

### 26 · 设置 (PRD 全局)
**入口：**
- 底部 TabBar "我的" → `26-settings.html`

**子入口：**
- 关键词守望 → `27-keyword-watch.html`
- 分身市场 → `28-agent-market.html`
- 隐私设置 → 私密会话配置
- 记忆管理 → `11-agent-edit.html`

---

### 27 · 关键词守望 (PRD §4.9.3)
**入口：**
- `26-settings.html` → 关键词守望菜单项 → `27-keyword-watch.html`

**功能：**
- 群聊关键词监控
- 分身先回复选项
- 命中历史记录

---

### 28 · 分身市场 (PRD §4.1.7)
**入口：**
- `10-agents.html` → 分身市场链接 → `28-agent-market.html`
- `26-settings.html` → 发现分身模板

**功能：**
- 达人模板浏览
- 分类筛选
- 一键导入

---

## 三、完整页面清单与导航

| # | 页面 | 入口来源 | 主要链接去向 |
|---|------|----------|--------------|
| 01 | 欢迎页 | 启动 | → 02-create-agent |
| 02 | 创建分身 | 01, 10 | → 03-byok |
| 03 | BYOK | 02 | → 04-home |
| 04 | 消息首页 | TabBar | → 05-chat, 06-chat-hosted |
| 05 | 聊天本人 | 04 | → 06, 09-autonomy |
| 05+ | 聊天增强 | index | 交互演示版 |
| 06 | 聊天托管 | 04, 05 | → 07-briefing, 24-conflict |
| 07 | 接管简报 | 06 | → 08-copilot |
| 08 | 副驾驶 | 07 | → 05-chat |
| 09 | 托管设置 | 05 | → 返回聊天 |
| 10 | 我的分身 | TabBar | → 11-agent-edit, 28-market |
| 11 | 分身编辑 | 10 | → 返回10 |
| 12 | 供应商 | 26子页面 | → 13-usage |
| 13 | 用量看板 | 12 | → 返回12 |
| 14 | 轻友圈 | TabBar | → 15-draft, 17-activity |
| 15 | 草稿 | 14 | → 发布/返回 |
| 16 | 审核队列 | 14 | → 批量处理 |
| 17 | 活动 | 14, 16 | → 群聊 |
| 18 | 关系资产 | TabBar | → 19-calendar, 05-chat |
| 19 | 社交日历 | 18 | → 05-chat |
| 20 | 群摘要 | 群聊 | → 话题跳转 |
| 21 | 记忆博物馆 | 18 | → 22-report |
| 22 | 年度报告 | 21 | → 分享海报 |
| 23 | 每日摘要 | 推送 | → 各详情页 |
| **24** | **冲突调解** | **06** | **→ 07-briefing** |
| **25** | **私密会话** | **聊天菜单** | **加密对话** |
| **26** | **设置** | **TabBar** | **→ 12, 27, 28** |
| **27** | **关键词守望** | **26** | **→ 命中详情** |
| **28** | **分身市场** | **10, 26** | **→ 导入分身** |

---

## 四、按钮点击路径验证

### ✅ 已验证的导航链接

1. **冲突调解入口**
   - `06-chat-hosted.html` 按钮 → `24-conflict.html` ✓

2. **分身市场入口**
   - `10-agents.html` 点击"分身市场" → `28-agent-market.html` ✓

3. **设置页入口**
   - TabBar "我的" → `26-settings.html` ✓

4. **关键词守望入口**
   - `26-settings.html` 菜单 → `27-keyword-watch.html` ✓

5. **供应商入口**
   - `26-settings.html` → 大模型密钥管理

---

## 五、设计文件位置

```
/Users/endymionyang/Documents/Codex/AIMessage/design/
├── index.html          # 设计画廊（28屏总览）
├── assets/
│   ├── base.css        # 设计系统 v2.0（温暖色调）
│   └── ui.js           # 交互脚本
└── screens/
    ├── 01-welcome.html
    ├── 02-create-agent.html
    ├── ...
    ├── 24-conflict.html      # 新增
    ├── 25-private-chat.html  # 新增
    ├── 26-settings.html      # 新增
    ├── 27-keyword-watch.html # 新增
    └── 28-agent-market.html  # 新增
```

---

## 六、预览方式

浏览器打开：
```
/Users/endymionyang/Documents/Codex/AIMessage/design/index.html
```

点击任意手机框可跳转到对应原型页面，页面间导航链接已全部打通。
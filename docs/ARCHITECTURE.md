# AIMessage 技术架构设计

> 版本：v0.1（草案） ｜ 日期：2026-07-21 ｜ 配套文档：docs/PRD.md

---

## 1. 架构总览

### 1.1 设计原则

1. **IM 与 AI 解耦**：消息系统不感知 AI；AI 引擎作为"特殊客户端/参与者"挂在消息总线上，故障互不影响。
2. **BYOK 优先**：大模型调用走统一 LLM 网关，用户 Key 加密保管，平台不绑定任何供应商。
3. **端上优先的隐私**：相册预筛、人脸聚类、敏感判断尽量在设备端完成，最小化上云数据。
4. **AI 行为可审计**：每条 AI 产生的消息/互动全链路留痕（哪个Agent、哪个模型、什么提示词、为什么发送）。

### 1.2 总体架构图

```mermaid
flowchart TB
    subgraph Client["客户端 (iOS / Android / Desktop)"]
        UI[UI 层<br/>会话/分身/轻友圈]
        LocalAI[端上智能<br/>相册预筛·人脸聚类·敏感过滤]
        LocalDB[(加密本地库<br/>消息/记忆缓存)]
        KeyStore[系统钥匙串<br/>API Key 主存储]
    end

    subgraph Edge["接入层"]
        WS[WebSocket 网关<br/>长连接·心跳·鉴权]
        API[REST/GraphQL API 网关]
        Push[推送通道<br/>APNs/FCM/厂商通道]
    end

    subgraph Core["IM 核心域"]
        MsgSvc[消息服务<br/>收发·存储·已读]
        ConvSvc[会话服务<br/>模式/托管状态]
        UserSvc[用户与通讯录]
        MediaSvc[媒体服务<br/>上传·转码·CDN]
        Bus{{消息事件总线<br/>Kafka/NATS}}
    end

    subgraph AIDomain["AI 域"]
        AgentEngine[Agent 引擎<br/>托管状态机·编排]
        Memory[记忆服务<br/>向量库+结构化画像]
        LLMGW[LLM 网关<br/>BYOK·路由·配额·审计]
        Guard[安全护栏<br/>敏感承诺·升级信号]
        MomentAI[轻友圈智能<br/>素材分析·草稿·互动策略]
        Scheduler[调度器<br/>限频·回合熔断·定时任务]
    end

    subgraph Social["社交域"]
        MomentSvc[轻友圈服务<br/>Feed·点赞评论]
        ActivitySvc[活动服务<br/>组局·投票·提醒]
    end

    subgraph Data["数据层"]
        PG[(PostgreSQL<br/>业务数据+pgvector)]
        Redis[(Redis<br/>在线状态/缓存/队列)]
        S3[(对象存储<br/>媒体/附件)]
        OLAP[(ClickHouse<br/>用量/行为分析)]
    end

    Client <--> WS & API
    WS --> MsgSvc
    API --> UserSvc & ConvSvc & MomentSvc
    MsgSvc --> Bus
    Bus --> AgentEngine
    AgentEngine <--> Memory & LLMGW & Guard
    Scheduler --> AgentEngine & MomentAI
    MomentAI --> LLMGW
    AgentEngine --> MsgSvc
    MomentAI --> MomentSvc
    MsgSvc & ConvSvc & MomentSvc --> PG & Redis
    MediaSvc --> S3
    LLMGW --> OLAP
    Push --> Client
```

### 1.3 域划分与边界

| 域 | 职责 | 关键约束 |
|---|---|---|
| IM 核心域 | 消息可靠投递、多端同步、媒体 | 不依赖任何 LLM；AI 域整体宕机时真人聊天不受影响 |
| AI 域 | 托管回复、摘要、轻友圈智能 | 以"消费者"身份订阅消息事件；可被整体降级关闭 |
| 社交域 | 轻友圈、互动、活动 | AI 互动通过"代理执行"接口写入，强制标识 |
| 数据层 | 持久化、缓存、分析 | 消息与记忆按用户分区，支持单用户删除 |

---

## 2. 客户端架构

### 2.1 技术选型建议

| 方案 | 优点 | 缺点 | 结论 |
|---|---|---|---|
| Flutter 单代码库 | 双端一致、迭代快、IM UI 成熟 | 端上 ML/相册深度能力需写 Platform Channel | **推荐（MVP）** |
| 原生 Swift+Kotlin 双端 | 性能与系统能力最佳 | 人力×2，初创成本高 | 团队>10人时再考虑 |
| React Native | 生态大 | 长列表/音视频体验一般 | 备选 |

> 端上智能模块（相册索引、人脸聚类）用原生代码实现：iOS 用 `PhotoKit + Vision`，Android 用 `MediaStore + ML Kit`，通过 Channel 暴露给 Flutter。这部分天然与平台绑定，无需强求跨端。

### 2.2 客户端分层

```
┌─────────────────────────────────────────┐
│ Feature 层: 聊天 / 分身 / 轻友圈 / 设置   │
├─────────────────────────────────────────┤
│ State 层: 会话状态机(本人/托管/副驾驶)    │
├─────────────────────────────────────────┤
│ Sync 层: WS长连接管理·增量同步·离线队列   │
├─────────────────────────────────────────┤
│ Local 层: SQLCipher本地库·文件缓存·钥匙串 │
├─────────────────────────────────────────┤
│ EdgeAI 层: 相册索引·预筛·(可选)端侧小模型  │
└─────────────────────────────────────────┘
```

关键端上职责：
- **Key 保管**：API Key 默认只存系统 Keychain/Keystore，云端仅存"加密副本"（见 §8.2）。
- **相册管道**：`授权 → 增量拉取 → 端上预筛（模糊/截图/重复/敏感）→ 指纹与元数据上传 → 云端视觉分析`。原图仅在为生成内容时按需上传，且单张授权可撤回。
- **会话状态机**：`本人模式 ⇄ 托管模式`，托管中用户进入 → `接管简报 → 副驾驶模式`；状态变更实时同步服务端并影响 Agent 引擎行为。

---

## 3. IM 核心域

### 3.1 技术选型

| 组件 | 选型 | 理由 |
|---|---|---|
| 长连接 | 自研 WebSocket 网关（Go） | 协议可控、方便扩展 AI 信令；MQTT 为备选 |
| 消息模型 | 写扩散 + 会话级 seq | 单聊/中小群（<500）写扩散简单可靠；大群后续读扩散 |
| 消息 ID | 服务端全局单调 ID + 会话内 seq | 保证同步与去重 |
| 事件总线 | NATS（MVP）→ Kafka（规模化） | Agent 引擎、摘要、统计都消费消息流 |
| 存储 | PostgreSQL（消息元数据）+ 对象存储（媒体）+ Redis（在线态/未读） | MVP 单机 PG 足够；消息表按会话 hash 分区预留 |

> 替代路径：基于开源 OpenIM/Matrix 二次开发可省 4-6 周，但 AI 消息元数据、托管信令、审计字段仍需深度定制。**建议自研轻量协议**，因为 AI 是一等公民，消息元数据结构（发送者类型、Agent ID、模型、置信度、审计链）是核心资产。

### 3.2 消息协议（精简示意）

```json
{
  "msg_id": "01J...ULID",
  "conv_id": "c_123",
  "seq": 4821,
  "sender": { "uid": "u_1", "type": "agent", "agent_id": "ag_7" },
  "client_msg_id": "uuid-去重",
  "body": { "type": "text|image|video|card|system", "content": "..." },
  "ai_meta": {
    "disclosure": true,
    "provider": "deepseek", "model": "deepseek-chat",
    "autonomy": "L3", "audit_id": "au_555"
  },
  "ts": 1753094400000
}
```

- `sender.type`：`human | agent | system`，客户端据此渲染 AI 角标（合规标识）。
- `ai_meta.audit_id`：点击可查看"这条消息 AI 为什么这样回"（提示词版本、命中的记忆、护栏结果）。

### 3.3 会话模式状态机（服务端权威）

```
        开启托管                 用户进入/手动接管
[本人模式] ────────► [AI托管模式] ────────► [接管简报] ──► [本人模式]
    ▲                     │                       
    │                     │ 触发升级信号(护栏)      
    │                     ▼                       
    └────────────── [待接管(暂停AI)+强提醒] ◄────────┘
```

状态存于 `conversations.mode`，消息服务在投递前检查：托管会话的新消息**不打扰用户**（不推送或合并推送），除非命中升级规则。

---

## 4. AI 域（核心）

### 4.1 Agent 引擎 —— 托管状态机与编排

Agent 引擎是事件驱动服务，消费消息事件，为每个"托管会话"维护一个运行时实例：

```mermaid
flowchart LR
    E[新消息事件] --> F{命中托管规则?}
    F -- 否 --> X[忽略]
    F -- 是 --> CTX[组装上下文]
    CTX --> GEN[LLM 生成<br/>经 LLM 网关]
    GEN --> G{护栏检查}
    G -- 拦截 --> ESC[升级: 暂停托管+通知用户+生成简报]
    G -- 通过 --> A{自主级别}
    A -- L1 --> DRAFT[生成草稿推送用户]
    A -- L2 --> HOLD[延迟队列<br/>N分钟无否决则发]
    A -- L3 --> SEND[直接发送<br/>带AI标识]
    DRAFT & HOLD & SEND --> AUD[审计落库]
```

**上下文组装（Context Builder）** 分层控制 token 成本：

| 层 | 内容 | 来源 | 预算占比 |
|---|---|---|---|
| 人设层 | Agent system prompt、语气示例 | Agent 配置 | 15% |
| 记忆层 | 用户画像、对方画像、历史关键事实 | 记忆服务检索（Top-K） | 20% |
| 会话层 | 滚动摘要 + 结构化状态（待办/承诺/情绪） | 会话记忆 | 25% |
| 消息层 | 最近 N 条原文（滑窗） | 消息服务 | 40% |

**结构化会话状态**（每条 AI 回复后增量更新，JSON 存 Redis+异步落 PG）：

```json
{
  "summary": "在讨论周末露营，对方倾向怀柔...",
  "todos": ["用户答应发装备清单"],
  "commitments": ["周六前确认人数"],
  "sentiment": { "peer": "positive", "trend": "up" },
  "open_loops": ["费用AA方式未定"]
}
```

接管简报 = 该状态 + 最近摘要 + LLM 生成"3 个继续方向"，预计算缓存，用户点开会话时 **<1s 可展示**，无需实时等待大模型。

### 4.2 AI-to-AI 防护（Scheduler + 熔断）

| 机制 | 规则 |
|---|---|
| 限频 | 单会话 AI 消息 ≤ 6 条/分钟；双方均 AI 时 ≤ 3 条/分钟 |
| 回合上限 | 连续 AI-to-AI ≥ 30 回合无真人介入 → 暂停，生成阶段摘要推双方用户 |
| 相似度熔断 | 最近 5 条语义相似度 > 0.9（车轱辘话）→ 熔断并换话题或暂停 |
| 成本熔断 | 单会话日 token 超预算 → 降级为小模型或暂停 |

### 4.3 记忆服务

- **三层记忆**：工作记忆（会话状态，Redis）→ 情景记忆（会话摘要，PG）→ 语义记忆（用户/对方画像、事实，pgvector 检索）。
- **写入策略**：每个会话结束时（或每 20 条消息）由"记忆萃取"任务用小模型抽取事实，写入向量库，附 `source_msg_id` 可溯源。
- **用户可控**：记忆管理界面可查看/编辑/删除每条记忆（PRD 4.1.6），删除级联到向量库。
- 向量库 MVP 用 **pgvector**，规模上来后可迁 Qdrant/Milvus。

### 4.4 安全护栏（Guard）

两级护栏，独立于生成模型（避免被提示词注入绕过）：

1. **生成前**：注入"禁区清单"到 system prompt（不承诺转账/合同、不替用户答应见面、对方要求真人必须升级）。
2. **生成后**（强制）：小模型分类器 + 规则引擎双检：
   - 金钱/合同/承诺类 → 拦截，升级真人；
   - 对方情绪负面/明确要真人 → 升级；
   - 涉政、涉黄、违法 → 走内容审核管道（对接第三方审核 API），命中即拦截并记录。

### 4.5 轻友圈智能管道（MomentAI）

```mermaid
flowchart TB
    P[端上增量索引<br/>预筛+指纹] --> UP[元数据+按需原图上传]
    UP --> AN[视觉分析<br/>场景/事件/美食/宠物/文案素材]
    AN --> CL[今日事件聚类]
    CL --> DRAFT[草稿生成<br/>选图+排版+文案]
    DRAFT --> PM{发布模式}
    PM -- 仅草稿 --> BOX[草稿箱]
    PM -- 确认 --> NT[推送确认]
    PM -- 自动白名单 --> PUB[发布+AI标识]
    FEED[好友动态流] --> SCAN[互动策略器<br/>频率/风格/禁区]
    SCAN --> ACT{点赞/评论}
    ACT --> |L2| QUEUE[审核队列]
    ACT --> |L3| DO[执行+标识]
    SCAN --> OPP{组局机会?} --> CARD[活动卡片→活动服务]
```

- **视觉分析**走用户配置的视觉模型（BYOK 的视觉模型字段）；未配置则平台模型。
- **人物隐私**：人脸仅在端上聚类并映射到用户标注的密友昵称；云端只收到"照片中含密友A"的标签，不收人脸特征。
- **互动禁区**：动态含伤病/丧事/分手等敏感信号时，禁止自动评论（小模型分类器判定）。

---

## 5. LLM 网关（BYOK 核心）

### 5.1 职责

统一抽象各供应商协议 → 为上层提供 `chat()` / `vision()` / `embed()` 三类接口；负责 Key 管理、模型路由、配额与成本、全量审计。

### 5.2 模型路由

```
请求(用途: 对话/视觉/摘要/分类, agent_id)
  → 查路由表：Agent 覆盖配置 → 用户全局配置 → 平台默认
  → 供应商健康检查（失败率/延迟熔断）
  → 主模型调用 → 失败回退备用模型（用户可配 fallback）
```

成本策略：摘要、记忆萃取、护栏分类、互动判定等"内部用途"强制路由到**小模型档**（如 deepseek-chat / gpt-mini 级），对话才用大模型，整体 token 成本可降 60%+。

### 5.3 Key 管理（详见 §8.2）

- Key 以**信封加密**存于 `provider_keys` 表：DEK 加密 Key 明文，KEK 由 KMS/平台主密钥保护，运行时仅在内存解密，调用即弃。
- 可选"纯端上模式"：Key 不上云，客户端直连供应商（仅对话功能可用；AI 托管等云端功能将不可用，需在 UI 明示权衡）。
- 审计：`llm_calls` 表记录每次调用的用途、模型、token、成本、耗时、关联 audit_id（不记录 Key）。

### 5.4 供应商适配层

```go
type Provider interface {
    Chat(ctx, ChatRequest) (ChatResponse, error)
    Vision(ctx, VisionRequest) (VisionResponse, error)
    Embed(ctx, EmbedRequest) (EmbedResponse, error)
    Models(ctx) ([]Model, error)   // 用于 Key 校验
}
```
预置：OpenAI 兼容（覆盖 DeepSeek/通义/智谱/Moonshot/OpenRouter/Ollama）、Anthropic、Gemini。新增供应商≈实现一个 Adapter，配置化注册。

---

## 6. 社交域

- **轻友圈服务**：Feed 写扩散（好友圈规模天然小）；动态带 `origin: human|ai_assisted|ai_auto` 标识。
- **互动代理接口**：AI 点赞/评论必须经 `POST /interactions?actor=agent`，服务端强制校验：频率配额、禁区、标识，杜绝绕过。
- **活动服务**：活动卡片是一种特殊消息类型（`body.type=card/activity`），内含投票状态机；与群聊、日程提醒打通。

---

## 7. 数据模型（核心表）

```sql
users(id, phone, nickname, avatar, status, created_at)
agents(id, user_id, name, avatar, persona_prompt, style_json,
       default_provider_id, autonomy_default, created_at)
hosting_rules(id, agent_id, scope_type[contact|group], scope_id,
              autonomy[L1|L2|L3], schedule_json, priority)
provider_keys(id, user_id, provider, enc_key_blob, base_url,
              label, purpose_default[chat|vision|summary], status)
conversations(id, type[direct|group], mode[human|hosted|paused],
              host_agent_id, state_json, updated_at)
messages(id, conv_id, seq, sender_uid, sender_type, agent_id,
         body_json, ai_meta_json, created_at)          -- 分区表
memories(id, user_id, agent_id, kind[profile|peer|fact],
         content, embedding, source_msg_id, expires_at)
moments(id, user_id, origin, content_json, media_ids, visibility, created_at)
interactions(id, moment_id, actor_uid, actor_type, agent_id,
             kind[like|comment], content, audit_id, created_at)
activities(id, creator_uid, conv_id, title, time_range,
           location, poll_json, status)
llm_calls(id, user_id, agent_id, purpose, provider, model,
          tokens_in, tokens_out, cost_est, latency_ms, audit_id, created_at)
audit_trail(id, actor, action, payload_json, created_at)   -- AI行为全留痕
media_assets(id, owner_uid, phash, tags_json, event_cluster_id,
             local_only, uploaded, created_at)
```

---

## 8. 安全与隐私架构

### 8.1 消息加密的根本权衡（重要决策）

| 方案 | AI 托管 | 隐私强度 | 结论 |
|---|---|---|---|
| 全量 E2EE（Signal 协议） | ❌ 服务端无法读消息，AI 无法代聊 | 最高 | 用于"私密会话"模式（PRD 4.7.3） |
| 传输加密+静态加密（服务端可读） | ✅ | 中（信任平台） | **默认模式**，UI 明示"AI 会话服务端可处理" |
| 端侧模型代聊 | ✅（仅轻量） | 高 | 远期探索，端侧算力足够时 |

默认模式防护：TLS1.3 + 字段级加密（消息体 AES-GCM，密钥按用户分区）+ 静态加密 + 客户端 SQLCipher。员工访问生产数据走审计审批。

### 8.2 BYOK Key 保护

```
用户输入 Key
  ├─ 默认: 仅存设备钥匙串；云端存"是否存在+用途配置"
  │        （云端AI功能需用户主动点"同步到云端以启用AI托管"）
  └─ 云同步: 设备端用信封加密后上传
             DEK(随机) 加密 Key → KMS保护的KEK 加密 DEK
             服务端永不写明文日志；LLM网关内存解密，单次调用即弃
支持一键吊销与轮换；泄露演练纳入运维手册
```

### 8.3 合规管道

- 所有 UGC（消息中公开部分、轻友圈、评论）过内容审核（文本+图像），命中分级处置。
- AI 生成内容双标识：平台内显性角标 + 元数据隐式标识（符合国内《人工智能生成合成内容标识办法》）。
- 算法备案、生成式 AI 服务备案在 M1 期间并行启动（周期 2-4 个月，是关键路径）。

---

## 9. 部署与基础设施

| 层 | MVP | 规模化 |
|---|---|---|
| 计算 | 单区域 K8s（3 节点起）/ 或 docker-compose 起步 | 多区域、AI 域独立弹性伸缩（GPU 不需要——模型全走外部 API） |
| 网关 | NGINX Ingress + WS 长连接层（可无状态水平扩展，Redis 维护路由） | 同左 + 全球加速 |
| 数据 | RDS PostgreSQL + ElastiCache Redis + S3/MinIO | PG 分片（按 user_id）、消息表迁 Cassandra/TiDB 可选项 |
| 观测 | OpenTelemetry + Prometheus + Loki；LLM 调用全链路追踪（Langfuse 自托管） | 同左 |
| CI/CD | GitHub Actions → 镜像 → ArgoCD | 同左 |

成本要点：平台不跑 GPU 推理（BYOK + 外部 API），最大变动成本是**平台额度用户的 LLM 调用**（路由小模型+硬限额控制）与**媒体存储/带宽**。

---

## 10. 关键 API 草案（节选）

```
POST   /v1/agents                          创建分身
PATCH  /v1/agents/{id}/hosting-rules       配置托管规则
POST   /v1/providers/keys                  录入Key(密文)并校验
POST   /v1/conversations/{id}/hosting      {action: start|pause|takeover}
GET    /v1/conversations/{id}/briefing     接管简报(预计算)
POST   /v1/messages                        发消息(sender_type=human)
GET    /v1/moments/drafts                  今日草稿
POST   /v1/moments/{id}/publish            发布(模式校验)
GET    /v1/interactions/review-queue       AI互动审核队列
POST   /v1/interactions/{id}/approve       批量通过
GET    /v1/usage/summary                   用量成本看板
GET    /v1/audit/messages/{msg_id}         "AI为什么这样回"
WS     /v1/rt                              长连接(消息/状态/托管信令)
```

---

## 11. 技术选型速查表

| 模块 | 选型 | 备选 |
|---|---|---|
| 移动端 | Flutter 3 + Riverpod + Drift(SQLCipher) | 原生双端 |
| 服务端语言 | Go（IM/网关）+ Python（AI编排，LangGraph/自研） | 全 Go / Node |
| 实时 | 自研 WebSocket | MQTT(EMQX) / OpenIM |
| 总线 | NATS JetStream | Kafka |
| 数据库 | PostgreSQL 16 + pgvector | TiDB；向量迁 Qdrant |
| 缓存/队列 | Redis 7 | — |
| 存储 | S3 兼容（MinIO 私有部署/云 OSS）+ CDN | — |
| LLM 抽象 | 自研轻量网关（参考 LiteLLM 设计） | 直接嵌 LiteLLM 服务 |
| 端上 ML | iOS Vision / Android ML Kit | 端侧小模型(Gemini Nano 级) |
| 审核 | 第三方内容审核 API | 自建分类器 |
| 分析 | ClickHouse + Langfuse(LLM 观测) | BigQuery |

---

## 12. 风险与开放问题

1. **Flutter 长连接在 iOS 后台的限制**：依赖 APNs 补推，AI 代聊场景用户不在线时由服务端 Agent 引擎全权处理（天然优势：托管不依赖客户端在线）。
2. **相册全量索引的功耗**：端上索引限定充电+WiFi 时段，分批处理。
3. **供应商协议漂移**：适配层配契约测试（每日跑各 provider 冒烟用例）。
4. **AI-to-AI 的法律效力**：平台声明"AI 分身言论不构成用户本人承诺"，护栏兜底。
5. **开放问题**：是否引入联邦化（Matrix）让其他 IM 的 AI 也能接入？→ 建议 M4 后评估。

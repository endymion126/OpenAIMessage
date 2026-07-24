# AI 供应商配置规划

## 概述
AIMessage 支持多家AI供应商，用户可以在创建分身时选择不同的大模型"大脑"。配置分为两部分：
- **API Key**: 保存在手机本地钥匙串，确保安全
- **模型配置**: 保存到服务器后台，支持云端同步

---

## 供应商列表

### 1. 智谱AI (ZhipuAI)

**Base URL**: 固定，用户无需配置
```
https://open.bigmodel.cn/api/paas/v4
```

**API格式**: OpenAI兼容格式

**模型列表**:
| 模型ID | 描述 | 适用场景 |
|--------|------|----------|
| GLM-4.7-Flash | 默认，性价比最高 | 对话、摘要 |
| GLM-4-Flash | 快速响应 | 对话 |
| GLM-4 | 标准模型 | 对话、视觉 |
| GLM-4-Plus | 高级模型 | 复杂任务 |
| GLM-4-Long | 长上下文 | 长对话 |

**特点**:
- 固定endpoint，用户只需输入API Key
- 支持对话和视觉任务
- 价格实惠，适合个人用户

---

### 2. 阿里百炼 (Bailian)

**Base URL**: 多套餐可选
```
标准版:    https://dashscope.aliyuncs.com/compatible-mode/v1
北京节点:  https://dashscope.cn-beijing.aliyuncs.com/compatible-mode/v1
上海节点:  https://dashscope.cn-shanghai.aliyuncs.com/compatible-mode/v1
自定义:    用户输入
```

**API格式**: OpenAI兼容格式

**模型列表**:
| 模型ID | 描述 | 适用场景 |
|--------|------|----------|
| qwen-turbo | 快速模型 | 对话、摘要 |
| qwen-plus | 标准模型 | 对话 |
| qwen-max | 高级模型 | 复杂任务 |
| qwen-max-longcontext | 长上下文 | 长对话 |
| qwen-vl-plus | 视觉模型 | 图片分析 |
| qwen-vl-max | 高级视觉 | 图片分析 |

**特点**:
- 多区域节点可选，优化网络延迟
- 支持对话和视觉任务
- 企业版支持更多模型

---

### 3. 火山云 (Volcengine)

**Base URL**: 多套餐可选
```
华北: https://ark.cn-beijing.volces.com/api/v3
华东: https://ark.cn-shanghai.volces.com/api/v3
华南: https://ark.cn-guangzhou.volces.com/api/v3
自定义: 用户输入
```

**API格式**: OpenAI兼容格式

**模型列表**:
| 模型ID | 描述 | 适用场景 |
|--------|------|----------|
| doubao-pro-4k | 标准模型 | 对话、摘要 |
| doubao-pro-32k | 中等上下文 | 对话 |
| doubao-pro-128k | 长上下文 | 长对话 |
| doubao-vision-pro | 视觉模型 | 图片分析 |

**特点**:
- 多区域节点可选
- 需要在控制台创建推理接入点
- 支持对话和视觉任务

---

## 配置存储

### 前端本地存储 (钥匙串)
```json
{
  "zhipu_api_key": "用户输入的智谱API Key",
  "bailian_api_key": "用户输入的百炼API Key",
  "volcengine_api_key": "用户输入的火山API Key"
}
```

### 后端数据库存储
```sql
-- 用户AI配置表
CREATE TABLE user_ai_configs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  provider_id VARCHAR(50) NOT NULL,  -- zhipu/bailian/volcengine
  base_url TEXT NOT NULL,
  chat_model VARCHAR(100),
  vision_model VARCHAR(100),
  summary_model VARCHAR(100),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, provider_id)
);
```

---

## API设计

### 保存配置
```http
POST /v1/users/me/ai-configs
Content-Type: application/json

{
  "provider_id": "zhipu",
  "base_url": "https://open.bigmodel.cn/api/paas/v4",
  "chat_model": "GLM-4.7-Flash",
  "vision_model": "GLM-4",
  "summary_model": "GLM-4.7-Flash"
}
```

### 获取配置列表
```http
GET /v1/users/me/ai-configs
```

### 验证API Key (前端发起，不经过后端)
```javascript
// 直接调用供应商API验证
const response = await fetch(`${baseUrl}/models`, {
  headers: { 'Authorization': `Bearer ${apiKey}` }
});
```

---

## 安全策略

1. **API Key永不发送到后端**
   - 前端直接验证API Key
   - 存储在手机钥匙串
   - 使用时从本地读取

2. **模型配置保存到服务器**
   - 支持多设备同步
   - 支持云端备份

3. **请求加密**
   - 所有API请求使用HTTPS
   - WebSocket使用WSS加密

---

## 用户流程

1. 用户进入"配置大模型"页面
2. 选择供应商（智谱/百炼/火山）
3. 如果是百炼/火山，选择Base URL或输入自定义
4. 输入API Key，点击验证
5. 验证成功后，选择模型分配（对话/视觉/摘要）
6. 点击完成，配置保存到服务器

---

## 未来扩展

### 支持更多供应商
- DeepSeek (已规划)
- Moonshot (已规划)
- MiniMax (已规划)
- 自定义OpenAI兼容接口

### 支持Anthropic格式
- Claude系列模型
- 需要单独的API调用适配器

### 模型推荐
- 根据用户使用场景推荐最佳模型
- 显示模型价格对比
- 显示模型性能对比
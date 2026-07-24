-- 用户AI配置表
CREATE TABLE IF NOT EXISTS user_ai_configs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider_id VARCHAR(50) NOT NULL,  -- zhipu/bailian/volcengine
    base_url TEXT NOT NULL,
    chat_model VARCHAR(100),
    vision_model VARCHAR(100),
    summary_model VARCHAR(100),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(user_id, provider_id)
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_user_ai_configs_user_id ON user_ai_configs(user_id);

-- 注释
COMMENT ON TABLE user_ai_configs IS '用户AI供应商配置表';
COMMENT ON COLUMN user_ai_configs.provider_id IS '供应商ID: zhipu/bailian/volcengine';
COMMENT ON COLUMN user_ai_configs.base_url IS 'API Base URL';
COMMENT ON COLUMN user_ai_configs.chat_model IS '对话模型';
COMMENT ON COLUMN user_ai_configs.vision_model IS '视觉模型';
COMMENT ON COLUMN user_ai_configs.summary_model IS '摘要模型';
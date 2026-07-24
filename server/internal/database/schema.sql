-- AIMessage 数据库表结构
-- PostgreSQL 16 + pgvector

-- 启用扩展
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "vector";

-- 用户表
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE,
    nickname VARCHAR(50) NOT NULL,
    avatar TEXT,
    bio VARCHAR(500),
    status VARCHAR(20) DEFAULT 'active', -- active, inactive, banned
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 用户认证表
CREATE TABLE user_auths (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    password_hash VARCHAR(255), -- 可选，用于邮箱密码登录
    two_factor_enabled BOOLEAN DEFAULT FALSE,
    two_factor_secret VARCHAR(255),
    last_login_at TIMESTAMPTZ,
    last_login_ip VARCHAR(45),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 会话表 (刷新令牌)
CREATE TABLE sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    refresh_token_hash VARCHAR(255) NOT NULL,
    device_info JSONB,
    ip_address VARCHAR(45),
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 短信验证码表
CREATE TABLE verification_codes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone VARCHAR(20) NOT NULL,
    code VARCHAR(6) NOT NULL,
    purpose VARCHAR(20) NOT NULL, -- login, register, reset_password
    expires_at TIMESTAMPTZ NOT NULL,
    used BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 索引
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_sessions_user ON sessions(user_id);
CREATE INDEX idx_sessions_token ON sessions(refresh_token_hash);
CREATE INDEX idx_verification_codes_phone ON verification_codes(phone, purpose, created_at DESC);

-- 分身表
CREATE TABLE agents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(50) NOT NULL,
    avatar TEXT,
    persona_prompt TEXT NOT NULL,
    style JSONB, -- 语气、风格配置
    default_provider_id UUID, -- 默认供应商
    default_autonomy VARCHAR(5) DEFAULT 'L2', -- L1, L2, L3
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 托管规则表
CREATE TABLE hosting_rules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
    scope_type VARCHAR(20) NOT NULL, -- contact, group, all
    scope_id VARCHAR(50), -- 联系人ID或群ID
    autonomy VARCHAR(5) DEFAULT 'L2',
    schedule JSONB, -- 时段配置
    priority INT DEFAULT 0,
    enabled BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 供应商表
CREATE TABLE providers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider VARCHAR(50) NOT NULL, -- openai, deepseek, anthropic, etc.
    enc_key_blob TEXT NOT NULL, -- 加密后的API Key
    base_url VARCHAR(255), -- 自定义端点
    label VARCHAR(50),
    purpose_default VARCHAR(20), -- chat, vision, summary
    status VARCHAR(20) DEFAULT 'active',
    last_used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 索引
CREATE INDEX idx_agents_user ON agents(user_id);
CREATE INDEX idx_hosting_rules_agent ON hosting_rules(agent_id);
CREATE INDEX idx_providers_user ON providers(user_id);

-- 会话表 (聊天)
CREATE TABLE conversations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    type VARCHAR(20) NOT NULL, -- direct, group
    mode VARCHAR(20) DEFAULT 'human', -- human, hosted, paused
    host_agent_id UUID REFERENCES agents(id),
    state JSONB, -- 结构化状态：摘要、待办、承诺
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 好友关系表
CREATE TABLE friendships (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    friend_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL DEFAULT 'pending', -- pending, accepted, blocked
    alias VARCHAR(50), -- 备注名
    group_name VARCHAR(50), -- 分组名
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, friend_id)
);

-- 索引
CREATE INDEX idx_friendships_user ON friendships(user_id);
CREATE INDEX idx_friendships_friend ON friendships(friend_id);
CREATE INDEX idx_friendships_status ON friendships(status);

-- 会话参与者表
CREATE TABLE conversation_participants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    agent_id UUID REFERENCES agents(id) ON DELETE CASCADE,
    last_read_seq BIGINT DEFAULT 0,
    muted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(conversation_id, user_id, agent_id)
);

-- 消息表 (分区表)
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    seq BIGINT NOT NULL, -- 会话内序号
    sender_type VARCHAR(20) NOT NULL, -- human, agent, system
    sender_uid UUID REFERENCES users(id),
    agent_id UUID REFERENCES agents(id),
    body JSONB NOT NULL, -- {type: text|image|video|card, content: ...}
    ai_meta JSONB, -- {disclosure, provider, model, autonomy, audit_id}
    created_at TIMESTAMPTZ DEFAULT NOW()
) PARTITION BY HASH (conversation_id);

-- 创建消息分区 (示例：4个分区)
CREATE TABLE messages_p0 PARTITION OF messages FOR VALUES WITH (MODULUS 4, REMAINDER 0);
CREATE TABLE messages_p1 PARTITION OF messages FOR VALUES WITH (MODULUS 4, REMAINDER 1);
CREATE TABLE messages_p2 PARTITION OF messages FOR VALUES WITH (MODULUS 4, REMAINDER 2);
CREATE TABLE messages_p3 PARTITION OF messages FOR VALUES WITH (MODULUS 4, REMAINDER 3);

-- 索引
CREATE INDEX idx_messages_conv_seq ON messages(conversation_id, seq DESC);
CREATE INDEX idx_messages_created ON messages(created_at DESC);

-- 记忆表 (向量检索)
CREATE TABLE memories (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    agent_id UUID REFERENCES agents(id) ON DELETE SET NULL,
    kind VARCHAR(20) NOT NULL, -- profile, peer, fact, event
    content TEXT NOT NULL,
    embedding vector(1536), -- OpenAI embedding 维度
    source_msg_id UUID REFERENCES messages(id),
    metadata JSONB,
    expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 向量索引
CREATE INDEX idx_memories_embedding ON memories USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);
CREATE INDEX idx_memories_user ON memories(user_id);

-- 轻友圈动态表
CREATE TABLE moments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    origin VARCHAR(20) DEFAULT 'human', -- human, ai_assisted, ai_auto
    content JSONB NOT NULL,
    media_ids TEXT[],
    visibility VARCHAR(20) DEFAULT 'friends', -- friends, close_friends, public
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 互动表 (点赞/评论)
CREATE TABLE interactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    moment_id UUID NOT NULL REFERENCES moments(id) ON DELETE CASCADE,
    actor_uid UUID NOT NULL REFERENCES users(id),
    actor_type VARCHAR(20) NOT NULL, -- human, agent
    agent_id UUID REFERENCES agents(id),
    kind VARCHAR(20) NOT NULL, -- like, comment
    content TEXT,
    audit_id UUID, -- 审计ID
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 索引
CREATE INDEX idx_moments_user ON moments(user_id, created_at DESC);
CREATE INDEX idx_interactions_moment ON interactions(moment_id);

-- LLM调用审计表
CREATE TABLE llm_calls (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id),
    agent_id UUID REFERENCES agents(id),
    purpose VARCHAR(50) NOT NULL, -- chat, summary, vision, guard
    provider VARCHAR(50) NOT NULL,
    model VARCHAR(100) NOT NULL,
    tokens_in INT,
    tokens_out INT,
    cost_est DECIMAL(10, 6), -- 估算成本(美元)
    latency_ms INT,
    audit_id UUID,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 索引
CREATE INDEX idx_llm_calls_user ON llm_calls(user_id, created_at DESC);

-- 更新时间触发器
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 应用触发器
CREATE TRIGGER trigger_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_agents_updated_at BEFORE UPDATE ON agents FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_providers_updated_at BEFORE UPDATE ON providers FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_conversations_updated_at BEFORE UPDATE ON conversations FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_hosting_rules_updated_at BEFORE UPDATE ON hosting_rules FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_friendships_updated_at BEFORE UPDATE ON friendships FOR EACH ROW EXECUTE FUNCTION update_updated_at();
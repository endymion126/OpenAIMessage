-- 群聊功能数据库迁移
-- 
-- 为 conversations 表添加群聊相关字段
-- 为 conversation_participants 表添加角色字段

-- ============================================
-- 1. conversations 表添加群聊字段
-- ============================================

-- 添加群名称字段
ALTER TABLE conversations ADD COLUMN IF NOT EXISTS name VARCHAR(100);

-- 添加群头像字段
ALTER TABLE conversations ADD COLUMN IF NOT EXISTS avatar VARCHAR(500);

-- 添加群主ID字段（明确字段，不使用 host_agent_id）
ALTER TABLE conversations ADD COLUMN IF NOT EXISTS owner_id UUID REFERENCES users(id) ON DELETE SET NULL;

-- 添加索引
CREATE INDEX IF NOT EXISTS idx_conversations_type ON conversations(type);
CREATE INDEX IF NOT EXISTS idx_conversations_owner_id ON conversations(owner_id);

-- ============================================
-- 2. conversation_participants 表添加角色字段
-- ============================================

-- 添加角色字段（owner/admin/member）
ALTER TABLE conversation_participants ADD COLUMN IF NOT EXISTS role VARCHAR(20) DEFAULT 'member';

-- 添加群内昵称字段
ALTER TABLE conversation_participants ADD COLUMN IF NOT EXISTS nickname VARCHAR(50);

-- 添加索引
CREATE INDEX IF NOT EXISTS idx_conversation_participants_role ON conversation_participants(role);

-- ============================================
-- 3. 为现有数据设置默认值
-- ============================================

-- 私聊会话的 name 和 avatar 保持为 NULL
-- 参与者角色默认为 'member'
UPDATE conversation_participants 
SET role = 'member' 
WHERE role IS NULL;

-- ============================================
-- 4. 添加约束
-- ============================================

-- 角色约束
ALTER TABLE conversation_participants 
ADD CONSTRAINT check_role CHECK (role IN ('owner', 'admin', 'member'));

-- ============================================
-- 5. 添加注释
-- ============================================

COMMENT ON COLUMN conversations.name IS '群聊名称（私聊为 NULL）';
COMMENT ON COLUMN conversations.avatar IS '群聊头像 URL（私聊为 NULL）';
COMMENT ON COLUMN conversations.owner_id IS '群主用户 ID（私聊为 NULL）';
COMMENT ON COLUMN conversation_participants.role IS '群内角色：owner/admin/member';
COMMENT ON COLUMN conversation_participants.nickname IS '群内昵称';
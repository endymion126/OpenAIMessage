-- 添加会话参与者表的置顶和免打扰字段
ALTER TABLE conversation_participants 
ADD COLUMN IF NOT EXISTS pinned BOOLEAN DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS muted BOOLEAN DEFAULT FALSE;

-- 添加索引
CREATE INDEX IF NOT EXISTS idx_conversation_participants_pinned 
ON conversation_participants(user_id, pinned) WHERE pinned = TRUE;
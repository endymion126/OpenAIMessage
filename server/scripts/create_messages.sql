-- AIMessage messages 表修复（移除分区）
-- 如果messages表不存在，创建它

CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    seq BIGINT NOT NULL,
    sender_type VARCHAR(20) NOT NULL,
    sender_uid UUID REFERENCES users(id),
    agent_id UUID REFERENCES agents(id),
    body JSONB NOT NULL,
    ai_meta JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_messages_conv_seq ON messages(conversation_id, seq DESC);
CREATE INDEX IF NOT EXISTS idx_messages_created ON messages(created_at DESC);

-- 插入测试消息
-- 会话1的消息（小明 ↔ 小红）
INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, body, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 1, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"在吗？最近怎么样"}', NOW() - INTERVAL '2 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 2, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"很好啊！刚从旅行回来"}', NOW() - INTERVAL '2 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 3, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"去了哪里？好玩吗"}', NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 4, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"去了云南，超级美！给你发了照片"}', NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 5, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"image","content":"https://picsum.photos/400/300?random=1"}', NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 6, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"哇！真漂亮！下次带我一个"}', NOW() - INTERVAL '50 minutes'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 7, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"没问题！下次一起去"}', NOW() - INTERVAL '45 minutes'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 8, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"好呀！期待"}', NOW() - INTERVAL '40 minutes'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 9, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"对了，周末有时间聚聚吗"}', NOW() - INTERVAL '10 minutes'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 10, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"有啊！我们约个饭吧"}', NOW() - INTERVAL '5 minutes');

-- 会话2的消息（小明 ↔ 小李）
INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, body, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 1, 'human', 'a0000000-0000-0000-0000-000000000003', '{"type":"text","content":"那个项目进展怎么样了"}', NOW() - INTERVAL '1 day'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 2, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"基本完成了，还在测试"}', NOW() - INTERVAL '1 day'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 3, 'human', 'a0000000-0000-0000-0000-000000000003', '{"type":"text","content":"太棒了！有问题随时问我"}', NOW() - INTERVAL '1 day'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 4, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"好的，谢啦"}', NOW() - INTERVAL '23 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 5, 'human', 'a0000000-0000-0000-0000-000000000003', '{"type":"text","content":"对了，你看到那个新的AI框架了吗"}', NOW() - INTERVAL '23 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 6, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"还没，发我看看"}', NOW() - INTERVAL '22 hours');

-- 会话3的消息（小明 ↔ 小王，AI托管）
INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, agent_id, body, ai_meta, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 1, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"你好，我是小王，上周说的合作想确认下"}', NULL, NOW() - INTERVAL '3 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 2, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"你好小王！很高兴收到你的消息。关于合作的事情，我会尽快和小明确认并回复你。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '3 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 3, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"好的，那我这周末有空，方便的话我们约个时间"}', NOW() - INTERVAL '2 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 4, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"周末可以的！我会把你的时间偏好告诉小明，让他尽快回复你具体时间。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '2 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 5, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"太好了，那就麻烦你了"}', NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 6, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"不客气！期待我们的合作！"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 7, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"👍"}', NOW() - INTERVAL '30 minutes'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 8, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"收到！我会立即通知小明，请他确认具体时间。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '10 minutes');

SELECT '✅ 消息' as table_name, COUNT(*) as count FROM messages;
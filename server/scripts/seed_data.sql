-- AIMessage 模拟数据生成脚本（适配实际schema）
-- 使用方法: psql -U postgres -d aimessage_dev -f seed_data.sql

-- 清理旧数据
DELETE FROM conversation_participants;
DELETE FROM conversations;
DELETE FROM agents;
DELETE FROM users;

-- 创建测试用户
INSERT INTO users (id, phone, nickname, avatar, created_at, updated_at) VALUES
('a0000000-0000-0000-0000-000000000001', '18621273061', '小明', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaoming', NOW(), NOW()),
('a0000000-0000-0000-0000-000000000002', '13800138000', '小红', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaohong', NOW(), NOW()),
('a0000000-0000-0000-0000-000000000003', '13900139000', '小李', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaoli', NOW(), NOW()),
('a0000000-0000-0000-0000-000000000004', '13700137000', '小王', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaowang', NOW(), NOW());

-- 创建AI分身（使用实际字段）
INSERT INTO agents (id, user_id, name, personality, model_name, created_at) VALUES
('d0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'AI小助手', 'gentle', 'deepseek-chat', NOW());

-- 创建会话1：小明 ↔ 小红
INSERT INTO conversations (id, type, mode, created_at, updated_at) VALUES
('c0000000-0000-0000-0000-000000000001', 'direct', 'human', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '30 minutes');

INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 4, false, NOW()),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 4, false, NOW());

-- 创建会话2：小明 ↔ 小李
INSERT INTO conversations (id, type, mode, created_at, updated_at) VALUES
('c0000000-0000-0000-0000-000000000002', 'direct', 'human', NOW() - INTERVAL '1 day', NOW() - INTERVAL '10 minutes');

INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 3, false, NOW()),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 3, false, NOW());

-- 创建会话3：小明 ↔ 小王（AI托管）
INSERT INTO conversations (id, type, mode, host_agent_id, created_at, updated_at) VALUES
('c0000000-0000-0000-0000-000000000003', 'direct', 'hosted', 'd0000000-0000-0000-0000-000000000001', NOW() - INTERVAL '3 hours', NOW() - INTERVAL '5 minutes');

INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 3, false, NOW()),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000004', 3, false, NOW());

-- 验证数据
SELECT '✅ 用户数据' as type, COUNT(*) as count FROM users
UNION ALL
SELECT '✅ AI分身', COUNT(*) FROM agents
UNION ALL
SELECT '✅ 会话', COUNT(*) FROM conversations
UNION ALL
SELECT '✅ 参与者', COUNT(*) FROM conversation_participants;

-- 显示会话列表视图（模拟前端API返回）
SELECT 
    c.id,
    c.type,
    c.mode,
    c.updated_at,
    c.host_agent_id,
    '测试消息内容' as last_message,
    c.updated_at as last_message_time,
    0 as unread_count
FROM conversations c
ORDER BY c.updated_at DESC;

-- 显示用户列表
SELECT id, phone, nickname, avatar FROM users ORDER BY created_at;
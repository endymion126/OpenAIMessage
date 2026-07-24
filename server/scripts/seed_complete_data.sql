-- AIMessage 完整测试数据
-- 清理旧数据
DELETE FROM messages;
DELETE FROM conversation_participants;
DELETE FROM conversations;
DELETE FROM friendships;
DELETE FROM agents;
DELETE FROM users;

-- 创建测试用户（4个）
INSERT INTO users (id, phone, nickname, avatar, bio, created_at) VALUES
('a0000000-0000-0000-0000-000000000001', '18621273061', '小明', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaoming', '热爱生活的AI探索者', NOW() - INTERVAL '30 days'),
('a0000000-0000-0000-0000-000000000002', '13800138000', '小红', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaohong', '喜欢旅行和美食', NOW() - INTERVAL '25 days'),
('a0000000-0000-0000-0000-000000000003', '13900139000', '小李', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaoli', '科技爱好者', NOW() - INTERVAL '20 days'),
('a0000000-0000-0000-0000-000000000004', '13700137000', '小王', 'https://api.dicebear.com/7.x/avataaars/svg?seed=xiaowang', '运动达人', NOW() - INTERVAL '15 days');

-- 创建好友关系
INSERT INTO friendships (id, user_id, friend_id, status, alias, group_name, created_at) VALUES
-- 小明的好友
('f0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 'accepted', '小红妹妹', '家人', NOW() - INTERVAL '20 days'),
('f0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000003', 'accepted', '李哥', '朋友', NOW() - INTERVAL '15 days'),
('f0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000004', 'accepted', '王总', '工作', NOW() - INTERVAL '10 days'),
-- 小红的好友（反向关系）
('f0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'accepted', '明哥', '家人', NOW() - INTERVAL '20 days'),
-- 小李的好友
('f0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'accepted', '小明', '朋友', NOW() - INTERVAL '15 days'),
-- 小王的好友
('f0000000-0000-0000-0000-000000000006', 'a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'accepted', '小明', '工作', NOW() - INTERVAL '10 days');

-- 创建AI分身（小明有2个分身）
INSERT INTO agents (id, user_id, name, avatar, persona_prompt, status, created_at) VALUES
('d0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', '商务助理', 'https://api.dicebear.com/7.x/bottts/svg?seed=business', '我是小明的商务分身，专业、高效、礼貌。', 'active', NOW() - INTERVAL '10 days'),
('d0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', '生活小助手', 'https://api.dicebear.com/7.x/bottts/svg?seed=life', '我是小明的生活分身，轻松、幽默、贴心。', 'active', NOW() - INTERVAL '5 days');

-- 创建会话（3个单聊会话）
INSERT INTO conversations (id, type, mode, host_agent_id, created_at, updated_at) VALUES
-- 会话1：小明 ↔ 小红（最近活跃）
('c0000000-0000-0000-0000-000000000001', 'direct', 'human', NULL, NOW() - INTERVAL '2 days', NOW() - INTERVAL '5 minutes'),
-- 会话2：小明 ↔ 小李（一天前）
('c0000000-0000-0000-0000-000000000002', 'direct', 'human', NULL, NOW() - INTERVAL '5 days', NOW() - INTERVAL '1 day'),
-- 会话3：小明 ↔ 小王（AI托管）
('c0000000-0000-0000-0000-000000000003', 'direct', 'hosted', 'd0000000-0000-0000-0000-000000000001', NOW() - INTERVAL '3 days', NOW() - INTERVAL '10 minutes');

-- 添加会话参与者
INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at) VALUES
-- 会话1：小明 ↔ 小红
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 10, false, NOW() - INTERVAL '2 days'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 10, false, NOW() - INTERVAL '2 days'),
-- 会话2：小明 ↔ 小李
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 6, false, NOW() - INTERVAL '5 days'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 6, false, NOW() - INTERVAL '5 days'),
-- 会话3：小明 ↔ 小王（AI托管）
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 8, false, NOW() - INTERVAL '3 days'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000004', 8, false, NOW() - INTERVAL '3 days');

-- 创建消息（仅在messages表存在时）
-- 会话1的消息（小明 ↔ 小红）
-- 由于messages表未创建，这里用注释记录预期数据
-- INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, body, created_at) VALUES
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 1, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"在吗？最近怎么样"}', NOW() - INTERVAL '2 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 2, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"很好啊！刚从旅行回来"}', NOW() - INTERVAL '2 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 3, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"去了哪里？好玩吗"}', NOW() - INTERVAL '1 hour'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 4, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"去了云南，超级美！给你发了照片"}', NOW() - INTERVAL '1 hour'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 5, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"image","content":"https://picsum.photos/400/300?random=1"}', NOW() - INTERVAL '1 hour'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 6, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"哇！真漂亮！下次带我一个"}', NOW() - INTERVAL '50 minutes'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 7, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"没问题！下次一起去"}', NOW() - INTERVAL '45 minutes'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 8, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"好呀！期待"}', NOW() - INTERVAL '40 minutes'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 9, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"对了，周末有时间聚聚吗"}', NOW() - INTERVAL '10 minutes'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 10, 'human', 'a0000000-0000-0000-0000-000000000002', '{"type":"text","content":"有啊！我们约个饭吧"}', NOW() - INTERVAL '5 minutes');

-- 会话2的消息（小明 ↔ 小李）
-- INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, body, created_at) VALUES
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 1, 'human', 'a0000000-0000-0000-0000-000000000003', '{"type":"text","content":"那个项目进展怎么样了"}', NOW() - INTERVAL '1 day'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 2, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"基本完成了，还在测试"}', NOW() - INTERVAL '1 day'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 3, 'human', 'a0000000-0000-0000-0000-000000000003', '{"type":"text","content":"太棒了！有问题随时问我"}', NOW() - INTERVAL '1 day'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 4, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"好的，谢啦"}', NOW() - INTERVAL '23 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 5, 'human', 'a0000000-0000-0000-0000-000000000003', '{"type":"text","content":"对了，你看到那个新的AI框架了吗"}', NOW() - INTERVAL '23 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000002', 6, 'human', 'a0000000-0000-0000-0000-000000000001', '{"type":"text","content":"还没，发我看看"}', NOW() - INTERVAL '22 hours');

-- 会话3的消息（小明 ↔ 小王，AI托管）
-- INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, agent_id, body, ai_meta, created_at) VALUES
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 1, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"你好，我是小王，上周说的合作想确认下"}', NULL, NOW() - INTERVAL '3 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 2, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"你好小王！很高兴收到你的消息。关于合作的事情，我会尽快和小明确认并回复你。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '3 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 3, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"好的，那我这周末有空，方便的话我们约个时间"}', NOW() - INTERVAL '2 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 4, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"周末可以的！我会把你的时间偏好告诉小明，让他尽快回复你具体时间。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '2 hours'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 5, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"太好了，那就麻烦你了"}', NOW() - INTERVAL '1 hour'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 6, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"不客气！期待我们的合作！"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '1 hour'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 7, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"👍"}', NOW() - INTERVAL '30 minutes'),
-- (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 8, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"收到！我会立即通知小明，请他确认具体时间。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '10 minutes');

-- 验证数据
SELECT '✅ 用户' as table_name, COUNT(*) as count FROM users
UNION ALL SELECT '✅ 好友关系', COUNT(*) FROM friendships
UNION ALL SELECT '✅ AI分身', COUNT(*) FROM agents
UNION ALL SELECT '✅ 会话', COUNT(*) FROM conversations
UNION ALL SELECT '✅ 参与者', COUNT(*) FROM conversation_participants;

-- 显示好友列表（小明的好友）
SELECT 
    f.id,
    f.alias,
    f.group_name,
    u.nickname,
    u.avatar,
    u.bio,
    f.status,
    f.created_at
FROM friendships f
JOIN users u ON f.friend_id = u.id
WHERE f.user_id = 'a0000000-0000-0000-0000-000000000001'
ORDER BY f.created_at DESC;

-- 显示会话列表（小明的会话）
SELECT 
    c.id,
    c.type,
    c.mode,
    c.updated_at,
    c.host_agent_id,
    CASE c.mode
        WHEN 'hosted' THEN 'AI托管中'
        ELSE '本人模式'
    END as mode_text
FROM conversations c
WHERE c.id IN (
    SELECT DISTINCT conversation_id 
    FROM conversation_participants 
    WHERE user_id = 'a0000000-0000-0000-0000-000000000001'
)
ORDER BY c.updated_at DESC;
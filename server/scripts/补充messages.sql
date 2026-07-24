-- AIMessage 补充消息数据（会话3的AI托管消息）

-- 会话3的消息（小明 ↔ 小王，AI托管）
INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, agent_id, body, ai_meta, created_at) VALUES
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 1, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"你好，我是小王，上周说的合作想确认下"}', NULL, NOW() - INTERVAL '3 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 2, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"你好小王！很高兴收到你的消息。关于合作的事情，我会尽快和小明确认并回复你。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '3 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 3, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"好的，那我这周末有空，方便的话我们约个时间"}', NULL, NOW() - INTERVAL '2 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 4, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"周末可以的！我会把你的时间偏好告诉小明，让他尽快回复你具体时间。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '2 hours'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 5, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"太好了，那就麻烦你了"}', NULL, NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 6, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"不客气！期待我们的合作！"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '1 hour'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 7, 'human', 'a0000000-0000-0000-0000-000000000004', NULL, '{"type":"text","content":"👍"}', NULL, NOW() - INTERVAL '30 minutes'),
(gen_random_uuid(), 'c0000000-0000-0000-0000-000000000003', 8, 'agent', NULL, 'd0000000-0000-0000-0000-000000000001', '{"type":"text","content":"收到！我会立即通知小明，请他确认具体时间。"}', '{"disclosure":true,"provider":"deepseek","model":"deepseek-chat","autonomy":"L2"}', NOW() - INTERVAL '10 minutes');

SELECT '✅ 会话3消息' as table_name, COUNT(*) as count FROM messages WHERE conversation_id = 'c0000000-0000-0000-0000-000000000003';
SELECT '✅ 总消息数' as table_name, COUNT(*) as count FROM messages;
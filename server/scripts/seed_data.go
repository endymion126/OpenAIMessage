package main

import (
	"context"
	"fmt"
	"log"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
)

func main() {
	// 连接数据库
	connStr := "postgres://aimessage:aimessage_secret@localhost:5432/aimessage_dev?sslmode=disable"
	
	ctx := context.Background()
	pool, err := pgx.Connect(ctx, connStr)
	if err != nil {
		log.Fatalf("无法连接数据库: %v", err)
	}
	defer pool.Close(ctx)

	log.Println("开始生成模拟数据...")

	// 创建测试用户
	user1ID := uuid.New()
	user2ID := uuid.New()
	user3ID := uuid.New()
	user4ID := uuid.New()

	users := []struct {
		id       uuid.UUID
		phone    string
		nickname string
		avatar   string
	}{
		{user1ID, "18621273061", "小明", "https://api.dicebear.com/7.x/avataaars/png?seed=xiaoming"},
		{user2ID, "13800138000", "小红", "https://api.dicebear.com/7.x/avataaars/png?seed=xiaohong"},
		{user3ID, "13900139000", "小李", "https://api.dicebear.com/7.x/avataaars/png?seed=xiaoli"},
		{user4ID, "13700137000", "小王", "https://api.dicebear.com/7.x/avataaars/png?seed=xiaowang"},
	}

	for _, u := range users {
		_, err := pool.Exec(ctx, `
			INSERT INTO users (id, phone, nickname, avatar, created_at, updated_at)
			VALUES ($1, $2, $3, $4, NOW(), NOW())
			ON CONFLICT (phone) DO NOTHING
		`, u.id, u.phone, u.nickname, u.avatar)
		if err != nil {
			log.Printf("创建用户失败: %v", err)
		} else {
			log.Printf("创建用户: %s (%s)", u.nickname, u.phone)
		}
	}

	// 创建好友关系
	friendships := []struct {
		user1   uuid.UUID
		user2   uuid.UUID
		alias   string
	}{
		{user1ID, user2ID, "小红"},
		{user1ID, user3ID, "小李"},
		{user1ID, user4ID, "小王"},
	}

	for _, f := range friendships {
		_, err := pool.Exec(ctx, `
			INSERT INTO friendships (id, user_id, friend_id, status, alias, created_at)
			VALUES (gen_random_uuid(), $1, $2, 'accepted', $3, NOW())
			ON CONFLICT DO NOTHING
		`, f.user1, f.user2, f.alias)
		if err != nil {
			log.Printf("创建好友关系失败: %v", err)
		}

		// 双向好友关系
		_, err = pool.Exec(ctx, `
			INSERT INTO friendships (id, user_id, friend_id, status, alias, created_at)
			VALUES (gen_random_uuid(), $1, $2, 'accepted', $3, NOW())
			ON CONFLICT DO NOTHING
		`, f.user2, f.user1, "小明")
		if err != nil {
			log.Printf("创建好友关系失败: %v", err)
		}
	}

	// 创建会话
	conv1ID := uuid.New()
	_, err = pool.Exec(ctx, `
		INSERT INTO conversations (id, type, mode, created_at, updated_at)
		VALUES ($1, 'direct', 'human', NOW(), NOW())
	`, conv1ID)
	if err != nil {
		log.Printf("创建会话失败: %v", err)
	}

	// 添加参与者
	pool.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv1ID, user1ID)
	
	pool.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv1ID, user2ID)

	// 创建消息
	messages := []struct {
		content string
		seq     int64
		sender  uuid.UUID
	}{
		{"你好！最近怎么样？", 1, user2ID},
		{"挺好的，你呢？最近在忙什么？", 2, user1ID},
		{"我在准备一个新项目，挺有意思的", 3, user2ID},
		{"听起来不错！加油！", 4, user1ID},
	}

	for _, m := range messages {
		body := fmt.Sprintf(`{"type":"text","content":"%s"}`, m.content)
		_, err := pool.Exec(ctx, `
			INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, body, created_at)
			VALUES (gen_random_uuid(), $1, $2, 'human', $3, $4, NOW())
		`, conv1ID, m.seq, m.sender, body)
		if err != nil {
			log.Printf("创建消息失败: %v", err)
		}
	}

	// 创建第二个会话
	conv2ID := uuid.New()
	pool.Exec(ctx, `
		INSERT INTO conversations (id, type, mode, created_at, updated_at)
		VALUES ($1, 'direct', 'human', NOW(), NOW())
	`, conv2ID)
	
	pool.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv2ID, user1ID)
	
	pool.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv2ID, user3ID)

	messages2 := []struct {
		content string
		seq     int64
		sender  uuid.UUID
	}{
		{"周末有空吗？一起吃饭", 1, user3ID},
		{"好啊，去哪里吃？", 2, user1ID},
		{"上次那家川菜馆不错", 3, user3ID},
	}

	for _, m := range messages2 {
		body := fmt.Sprintf(`{"type":"text","content":"%s"}`, m.content)
		pool.Exec(ctx, `
			INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, body, created_at)
			VALUES (gen_random_uuid(), $1, $2, 'human', $3, $4, NOW())
		`, conv2ID, m.seq, m.sender, body)
	}

	// 创建第三个会话（托管模式）
	conv3ID := uuid.New()
	agentID := uuid.New()
	
	pool.Exec(ctx, `
		INSERT INTO agents (id, user_id, name, gender, personality, model_name, created_at)
		VALUES ($1, $2, 'AI小助手', 'female', 'gentle', 'deepseek-chat', NOW())
	`, agentID, user1ID)
	
	pool.Exec(ctx, `
		INSERT INTO conversations (id, type, mode, host_agent_id, created_at, updated_at)
		VALUES ($1, 'direct', 'hosted', $2, NOW(), NOW())
	`, conv3ID, agentID)
	
	pool.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv3ID, user1ID)
	
	pool.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv3ID, user4ID)

	// AI 托管消息
	aiMessages := []struct {
		content string
		seq     int64
		sender  uuid.UUID
		isAI    bool
	}{
		{"你好，我是小王的AI助手", 1, user4ID, false},
		{"我现在有点事，让AI帮我聊", 2, user4ID, false},
		{"好的，有什么我可以帮您的吗？", 3, user1ID, true},
	}

	for _, m := range aiMessages {
		body := fmt.Sprintf(`{"type":"text","content":"%s"}`, m.content)
		senderType := "human"
		if m.isAI {
			senderType = "agent"
		}
		pool.Exec(ctx, `
			INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, agent_id, body, created_at)
			VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, $6, NOW())
		`, conv3ID, m.seq, senderType, m.sender, agentID, body)
	}

	log.Println("✅ 模拟数据生成完成！")
	log.Println("用户1 (小明): 18621273061")
	log.Println("用户2 (小红): 13800138000")
	log.Println("用户3 (小李): 13900139000")
	log.Println("用户4 (小王): 13700137000")
}
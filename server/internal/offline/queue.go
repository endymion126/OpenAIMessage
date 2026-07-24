package offline

import (
	"context"
	"encoding/json"
	"time"

	"github.com/redis/go-redis/v9"

	"aimessage/pkg/models"
)

// OfflineMessage 离线消息结构
type OfflineMessage struct {
	ID             string          `json:"id"`
	ConversationID string          `json:"conversation_id"`
	Seq            int64           `json:"seq"`
	SenderType     string          `json:"sender_type"`
	SenderUID      string          `json:"sender_uid"`
	AgentID        *string         `json:"agent_id,omitempty"`
	Body           json.RawMessage `json:"body"`
	CreatedAt      int64           `json:"created_at"`
}

// Queue 离线消息队列
type Queue struct {
	redis *redis.Client
}

// NewQueue 创建离线消息队列
func NewQueue(redisClient *redis.Client) *Queue {
	return &Queue{redis: redisClient}
}

// Push 添加离线消息
func (q *Queue) Push(ctx context.Context, userID string, msg *models.Message) error {
	offlineMsg := OfflineMessage{
		ID:             msg.ID.String(),
		ConversationID: msg.ConversationID.String(),
		Seq:            msg.Seq,
		SenderType:     msg.SenderType,
		SenderUID:      "",
		Body:           nil,
		CreatedAt:      msg.CreatedAt.UnixMilli(),
	}

	if msg.SenderUID != nil {
		offlineMsg.SenderUID = msg.SenderUID.String()
	}
	if msg.AgentID != nil {
		agentIDStr := msg.AgentID.String()
		offlineMsg.AgentID = &agentIDStr
	}

	// 序列化消息体
	bodyBytes, err := json.Marshal(msg.Body)
	if err != nil {
		return err
	}
	offlineMsg.Body = bodyBytes

	// 序列化整条消息
	msgBytes, err := json.Marshal(offlineMsg)
	if err != nil {
		return err
	}

	// 存储到 Redis List（按时间顺序）
	key := q.getUserKey(userID)
	
	// 使用事务确保原子性
	pipe := q.redis.Pipeline()
	pipe.LPush(ctx, key, msgBytes)
	// 保留最近 100 条离线消息
	pipe.LTrim(ctx, key, 0, 99)
	// 设置 7 天过期
	pipe.Expire(ctx, key, 7*24*time.Hour)
	
	_, err = pipe.Exec(ctx)
	return err
}

// Pop 弹出离线消息（FIFO）
func (q *Queue) Pop(ctx context.Context, userID string) (*OfflineMessage, error) {
	key := q.getUserKey(userID)
	
	result, err := q.redis.RPop(ctx, key).Bytes()
	if err == redis.Nil {
		return nil, nil // 没有离线消息
	}
	if err != nil {
		return nil, err
	}

	var msg OfflineMessage
	if err := json.Unmarshal(result, &msg); err != nil {
		return nil, err
	}

	return &msg, nil
}

// PopBatch 批量弹出离线消息
func (q *Queue) PopBatch(ctx context.Context, userID string, limit int) ([]*OfflineMessage, error) {
	key := q.getUserKey(userID)
	
	// 获取消息（不移除）
	results, err := q.redis.LRange(ctx, key, -int64(limit), -1).Result()
	if err != nil {
		return nil, err
	}

	// 移除已获取的消息
	if len(results) > 0 {
		q.redis.LTrim(ctx, key, 0, -int64(len(results)+1))
	}

	messages := make([]*OfflineMessage, 0, len(results))
	for _, result := range results {
		var msg OfflineMessage
		if err := json.Unmarshal([]byte(result), &msg); err != nil {
			continue
		}
		messages = append(messages, &msg)
	}

	// 反转顺序（最旧的在前）
	for i, j := 0, len(messages)-1; i < j; i, j = i+1, j-1 {
		messages[i], messages[j] = messages[j], messages[i]
	}

	return messages, nil
}

// Peek 查看离线消息（不移除）
func (q *Queue) Peek(ctx context.Context, userID string, limit int) ([]*OfflineMessage, error) {
	key := q.getUserKey(userID)
	
	results, err := q.redis.LRange(ctx, key, 0, int64(limit-1)).Result()
	if err != nil {
		return nil, err
	}

	messages := make([]*OfflineMessage, 0, len(results))
	for _, result := range results {
		var msg OfflineMessage
		if err := json.Unmarshal([]byte(result), &msg); err != nil {
			continue
		}
		messages = append(messages, &msg)
	}

	return messages, nil
}

// Count 获取离线消息数量
func (q *Queue) Count(ctx context.Context, userID string) (int64, error) {
	key := q.getUserKey(userID)
	return q.redis.LLen(ctx, key).Result()
}

// Clear 清空离线消息
func (q *Queue) Clear(ctx context.Context, userID string) error {
	key := q.getUserKey(userID)
	return q.redis.Del(ctx, key).Err()
}

// getUserKey 获取用户的离线消息 key
func (q *Queue) getUserKey(userID string) string {
	return "offline:" + userID
}

// MarkDelivered 标记消息已送达
func (q *Queue) MarkDelivered(ctx context.Context, userID, messageID string) error {
	// 记录已送达消息，用于去重
	key := "delivered:" + userID
	return q.redis.SAdd(ctx, key, messageID).Err()
}

// IsDelivered 检查消息是否已送达
func (q *Queue) IsDelivered(ctx context.Context, userID, messageID string) (bool, error) {
	key := "delivered:" + userID
	return q.redis.SIsMember(ctx, key, messageID).Result()
}
package messages

import (
	"context"
	"errors"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	"aimessage/pkg/database"
	"aimessage/pkg/models"
)

var (
	ErrMessageNotFound = errors.New("message not found")
)

// CreateMessage 创建消息
func CreateMessage(ctx context.Context, conversationID uuid.UUID, seq int64, senderType string, senderUID, agentID *uuid.UUID, body models.JSONB, aiMeta *models.JSONB) (*models.Message, error) {
	msg := &models.Message{
		ID:             uuid.New(),
		ConversationID: conversationID,
		Seq:            seq,
		SenderType:     senderType,
		SenderUID:      senderUID,
		AgentID:        agentID,
		Body:           body,
		AiMeta:         aiMeta,
		CreatedAt:      time.Now(),
	}

	query := `
		INSERT INTO messages (id, conversation_id, seq, sender_type, sender_uid, agent_id, body, ai_meta, created_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
		RETURNING id, created_at
	`

	err := database.Pool.QueryRow(ctx, query,
		msg.ID, msg.ConversationID, msg.Seq, msg.SenderType, msg.SenderUID, msg.AgentID, msg.Body, msg.AiMeta, msg.CreatedAt,
	).Scan(&msg.ID, &msg.CreatedAt)

	if err != nil {
		return nil, err
	}

	return msg, nil
}

// GetMessagesByConversation 获取会话消息列表
func GetMessagesByConversation(ctx context.Context, conversationID uuid.UUID, limit, offset int) ([]models.Message, error) {
	query := `
		SELECT id, conversation_id, seq, sender_type, sender_uid, agent_id, body, ai_meta, created_at
		FROM messages
		WHERE conversation_id = $1
		ORDER BY seq DESC
		LIMIT $2 OFFSET $3
	`

	rows, err := database.Pool.Query(ctx, query, conversationID, limit, offset)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var messages []models.Message
	for rows.Next() {
		var msg models.Message
		err := rows.Scan(
			&msg.ID, &msg.ConversationID, &msg.Seq, &msg.SenderType, &msg.SenderUID, &msg.AgentID, &msg.Body, &msg.AiMeta, &msg.CreatedAt,
		)
		if err != nil {
			return nil, err
		}
		messages = append(messages, msg)
	}

	return messages, nil
}

// GetMessagesWithReadStatus 获取会话消息列表（包含已读状态和发送者信息）
func GetMessagesWithReadStatus(ctx context.Context, conversationID uuid.UUID, limit, offset int) ([]map[string]interface{}, error) {
	// 查询消息并关联发送者信息
	query := `
		SELECT 
			m.id, m.conversation_id, m.seq, m.sender_type, m.sender_uid, m.agent_id, m.body, m.ai_meta, m.created_at,
			u.nickname as sender_name,
			u.avatar as sender_avatar
		FROM messages m
		LEFT JOIN users u ON m.sender_uid = u.id
		WHERE m.conversation_id = $1
		ORDER BY m.seq DESC
		LIMIT $2 OFFSET $3
	`

	rows, err := database.Pool.Query(ctx, query, conversationID, limit, offset)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var messages []map[string]interface{}
	for rows.Next() {
		var (
			id, convID     uuid.UUID
			seq            int64
			senderType     string
			senderUID      *uuid.UUID
			agentID        *uuid.UUID
			body           models.JSONB
			aiMeta         *models.JSONB
			createdAt      time.Time
			senderName     *string  // 新增
			senderAvatar   *string  // 新增
		)
		err := rows.Scan(
			&id, &convID, &seq, &senderType, &senderUID, &agentID, &body, &aiMeta, &createdAt,
			&senderName, &senderAvatar,  // 新增
		)
		if err != nil {
			return nil, err
		}

		msg := map[string]interface{}{
			"id":              id.String(),
			"conversation_id": convID.String(),
			"seq":             seq,
			"sender_type":     senderType,
			"sender_uid":      senderUID,
			"sender_name":     senderName,     // 新增
			"sender_avatar":   senderAvatar,   // 新增
			"agent_id":        agentID,
			"body":            body,
			"ai_meta":         aiMeta,
			"created_at":      createdAt.Format(time.RFC3339),
			"read_by":         []interface{}{},
		}
		messages = append(messages, msg)
	}

	return messages, nil
}

// GetNextSeq 获取会话的下一个消息序号
func GetNextSeq(ctx context.Context, conversationID uuid.UUID) (int64, error) {
	var maxSeq int64
	query := `SELECT COALESCE(MAX(seq), 0) FROM messages WHERE conversation_id = $1`
	err := database.Pool.QueryRow(ctx, query, conversationID).Scan(&maxSeq)
	if err != nil {
		return 0, err
	}
	return maxSeq + 1, nil
}

// GetMessageByID 获取消息详情
func GetMessageByID(ctx context.Context, id uuid.UUID) (*models.Message, error) {
	msg := &models.Message{}
	query := `
		SELECT id, conversation_id, seq, sender_type, sender_uid, agent_id, body, ai_meta, created_at
		FROM messages WHERE id = $1
	`

	err := database.Pool.QueryRow(ctx, query, id).Scan(
		&msg.ID, &msg.ConversationID, &msg.Seq, &msg.SenderType, &msg.SenderUID, &msg.AgentID, &msg.Body, &msg.AiMeta, &msg.CreatedAt,
	)

	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrMessageNotFound
		}
		return nil, err
	}

	return msg, nil
}

// UpdateLastReadSeq 更新用户在会话中的最后已读序号
func UpdateLastReadSeq(ctx context.Context, conversationID, userID uuid.UUID, seq int64) error {
	query := `
		UPDATE conversation_participants
		SET last_read_seq = $3
		WHERE conversation_id = $1 AND user_id = $2
	`
	_, err := database.Pool.Exec(ctx, query, conversationID, userID, seq)
	return err
}

// GetLastReadSeq 获取用户在会话中的最后已读序号
func GetLastReadSeq(ctx context.Context, conversationID, userID uuid.UUID) (int64, error) {
	var seq int64
	query := `SELECT last_read_seq FROM conversation_participants WHERE conversation_id = $1 AND user_id = $2`
	err := database.Pool.QueryRow(ctx, query, conversationID, userID).Scan(&seq)
	if err != nil {
		return 0, err
	}
	return seq, nil
}
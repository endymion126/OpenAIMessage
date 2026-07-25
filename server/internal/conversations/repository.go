package conversations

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
	ErrConversationNotFound = errors.New("conversation not found")
	ErrNotParticipant        = errors.New("user is not a participant")
)

// CreateConversation 创建会话
func CreateConversation(ctx context.Context, convType string, creatorID uuid.UUID, participantIDs []uuid.UUID) (*models.Conversation, error) {
	conv := &models.Conversation{
		ID:        uuid.New(),
		Type:      convType,
		Mode:      "human",
		CreatedAt: time.Now(),
		UpdatedAt: time.Now(),
	}

	tx, err := database.Pool.Begin(ctx)
	if err != nil {
		return nil, err
	}
	defer tx.Rollback(ctx)

	// 插入会话
	query := `
		INSERT INTO conversations (id, type, mode, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5)
		RETURNING id, type, mode, created_at, updated_at
	`
	err = tx.QueryRow(ctx, query,
		conv.ID, conv.Type, conv.Mode, conv.CreatedAt, conv.UpdatedAt,
	).Scan(&conv.ID, &conv.Type, &conv.Mode, &conv.CreatedAt, &conv.UpdatedAt)
	if err != nil {
		return nil, err
	}

	// 插入参与者（创建者）
	_, err = tx.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
		VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
	`, conv.ID, creatorID)
	if err != nil {
		return nil, err
	}

	// 插入其他参与者
	for _, pid := range participantIDs {
		if pid != creatorID {
			_, err = tx.Exec(ctx, `
				INSERT INTO conversation_participants (id, conversation_id, user_id, last_read_seq, muted, created_at)
				VALUES (gen_random_uuid(), $1, $2, 0, false, NOW())
			`, conv.ID, pid)
			if err != nil {
				return nil, err
			}
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, err
	}

	return conv, nil
}

// GetOrCreateDirectConversation 获取或创建私聊会话
func GetOrCreateDirectConversation(ctx context.Context, userID1, userID2 uuid.UUID) (*models.Conversation, error) {
	// 先查找是否已存在会话
	query := `
		SELECT c.id, c.type, c.mode, c.created_at, c.updated_at
		FROM conversations c
		WHERE c.type = 'direct'
		AND EXISTS (
			SELECT 1 FROM conversation_participants cp1
			WHERE cp1.conversation_id = c.id AND cp1.user_id = $1
		)
		AND EXISTS (
			SELECT 1 FROM conversation_participants cp2
			WHERE cp2.conversation_id = c.id AND cp2.user_id = $2
		)
	`
	
	conv := &models.Conversation{}
	err := database.Pool.QueryRow(ctx, query, userID1, userID2).Scan(
		&conv.ID, &conv.Type, &conv.Mode, &conv.CreatedAt, &conv.UpdatedAt,
	)
	if err == nil {
		// 会话已存在
		return conv, nil
	}
	
	// 不存在，创建新会话
	return CreateConversation(ctx, "direct", userID1, []uuid.UUID{userID2})
}

// GetConversationByID 获取会话详情
func GetConversationByID(ctx context.Context, id uuid.UUID) (*models.Conversation, error) {
	conv := &models.Conversation{}
	query := `
		SELECT id, type, mode, host_agent_id, state, created_at, updated_at
		FROM conversations WHERE id = $1
	`
	err := database.Pool.QueryRow(ctx, query, id).Scan(
		&conv.ID, &conv.Type, &conv.Mode, &conv.HostAgentID, &conv.State, &conv.CreatedAt, &conv.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrConversationNotFound
		}
		return nil, err
	}
	return conv, nil
}

// ListUserConversations 获取用户的会话列表
func ListUserConversations(ctx context.Context, userID uuid.UUID, limit, offset int) ([]map[string]interface{}, error) {
	query := `
		SELECT 
			c.id, c.type, c.mode, c.updated_at,
			COALESCE(m.last_content, '') as last_message,
			m.last_created_at,
			COUNT(CASE WHEN msg.seq > cp.last_read_seq THEN 1 END) as unread_count,
			CASE 
				WHEN c.type = 'group' THEN c.name
				WHEN c.type = 'direct' THEN (
					SELECT u.nickname 
					FROM conversation_participants cp2
					JOIN users u ON cp2.user_id = u.id
					WHERE cp2.conversation_id = c.id AND cp2.user_id != $1
					LIMIT 1
				)
				ELSE NULL
			END as name,
			CASE 
				WHEN c.type = 'group' THEN c.avatar
				WHEN c.type = 'direct' THEN (
					SELECT u.avatar 
					FROM conversation_participants cp2
					JOIN users u ON cp2.user_id = u.id
					WHERE cp2.conversation_id = c.id AND cp2.user_id != $1
					LIMIT 1
				)
				ELSE NULL
			END as avatar,
			CASE
				WHEN c.type = 'group' THEN (
					SELECT COUNT(*) 
					FROM conversation_participants cp3 
					WHERE cp3.conversation_id = c.id
				)
				ELSE 0
			END as member_count,
			c.owner_id
		FROM conversations c
		JOIN conversation_participants cp ON c.id = cp.conversation_id AND cp.user_id = $1
		LEFT JOIN LATERAL (
			SELECT 
				conversation_id,
				body->>'content' as last_content,
				created_at as last_created_at
			FROM messages m_int
			WHERE m_int.conversation_id = c.id
			ORDER BY m_int.seq DESC
			LIMIT 1
		) m ON true
		LEFT JOIN messages msg ON c.id = msg.conversation_id
		GROUP BY c.id, c.type, c.mode, c.updated_at, m.last_content, m.last_created_at, c.name, c.avatar, c.owner_id
		ORDER BY COALESCE(m.last_created_at, c.created_at) DESC
		LIMIT $2 OFFSET $3
	`

	rows, err := database.Pool.Query(ctx, query, userID, limit, offset)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var conversations []map[string]interface{}
	for rows.Next() {
		var (
			id, convType, mode    string
			updatedAt             time.Time
			lastMessage           string
			lastCreatedAt         *time.Time
			unreadCount           int64
			name, avatar          *string
			memberCount           int64
			ownerID               *string
		)
		err := rows.Scan(&id, &convType, &mode, &updatedAt, &lastMessage, &lastCreatedAt, &unreadCount, &name, &avatar, &memberCount, &ownerID)
		if err != nil {
			return nil, err
		}

		conv := map[string]interface{}{
			"id":           id,
			"type":         convType,
			"mode":         mode,
			"updated_at":   updatedAt,
			"last_message": lastMessage,
			"unread":       unreadCount,
			"member_count": memberCount,
		}
		if name != nil {
			conv["name"] = *name
		}
		if avatar != nil {
			conv["avatar"] = *avatar
		}
		if lastCreatedAt != nil {
			conv["last_message_time"] = lastCreatedAt
		}
		if ownerID != nil {
			conv["owner_id"] = *ownerID
		}
		conversations = append(conversations, conv)
	}

	return conversations, nil
}

// IsParticipant 检查用户是否是会话参与者
func IsParticipant(ctx context.Context, conversationID, userID uuid.UUID) (bool, error) {
	var exists bool
	query := `SELECT EXISTS(SELECT 1 FROM conversation_participants WHERE conversation_id = $1 AND user_id = $2)`
	err := database.Pool.QueryRow(ctx, query, conversationID, userID).Scan(&exists)
	return exists, err
}

// UpdateConversationMode 更新会话模式
func UpdateConversationMode(ctx context.Context, id uuid.UUID, mode string, hostAgentID *uuid.UUID) error {
	query := `
		UPDATE conversations 
		SET mode = $2, host_agent_id = $3, updated_at = NOW()
		WHERE id = $1
	`
	_, err := database.Pool.Exec(ctx, query, id, mode, hostAgentID)
	return err
}

// GetConversationParticipants 获取会话参与者列表
func GetConversationParticipants(ctx context.Context, conversationID uuid.UUID) ([]uuid.UUID, error) {
	query := `
		SELECT user_id FROM conversation_participants 
		WHERE conversation_id = $1 AND user_id IS NOT NULL
	`
	rows, err := database.Pool.Query(ctx, query, conversationID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var participants []uuid.UUID
	for rows.Next() {
		var id uuid.UUID
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		participants = append(participants, id)
	}
	return participants, nil
}

// UpdateConversation 更新会话属性（置顶、免打扰等）
func UpdateConversation(ctx context.Context, id uuid.UUID, updates map[string]interface{}) error {
	if len(updates) == 0 {
		return nil
	}

	// 构建动态更新语句
	query := `UPDATE conversation_participants SET `
	args := []interface{}{id}
	i := 2
	
	for key, value := range updates {
		if i > 2 {
			query += ", "
		}
		query += key + " = $" + string(rune('0'+i))
		args = append(args, value)
		i++
	}
	query += " WHERE conversation_id = $1"

	_, err := database.Pool.Exec(ctx, query, args...)
	return err
}

// DeleteConversation 删除会话（软删除，移除参与者记录）
func DeleteConversation(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	// 删除参与者记录
	query := `DELETE FROM conversation_participants WHERE conversation_id = $1 AND user_id = $2`
	_, err := database.Pool.Exec(ctx, query, id, userID)
	return err
}
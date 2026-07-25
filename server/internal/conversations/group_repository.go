package conversations

import (
	"context"
	"errors"
	"log"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	"aimessage/pkg/database"
	"aimessage/pkg/models"
)

// CreateGroupConversation 创建群聊会话
func CreateGroupConversation(ctx context.Context, ownerID uuid.UUID, name string, avatar string, memberIDs []uuid.UUID) (*models.Conversation, error) {
	log.Printf("[CreateGroup] 开始创建群聊: ownerID=%s, name=%s, memberIDs=%v", ownerID, name, memberIDs)
	
	// 参数校验
	if len(memberIDs) < 1 {
		return nil, errors.New("at least 1 member required")
	}
	if len(memberIDs) > 199 {
		return nil, errors.New("too many members (max 200)")
	}

	tx, err := database.Pool.Begin(ctx)
	if err != nil {
		return nil, err
	}
	defer tx.Rollback(ctx)

	// 创建会话
	conversationID := uuid.New()
	now := time.Now()
	
	_, err = tx.Exec(ctx, `
		INSERT INTO conversations (id, type, mode, name, avatar, owner_id, created_at, updated_at)
		VALUES ($1, 'group', 'human', $2, $3, $4, $5, $5)
	`, conversationID, name, avatar, ownerID, now)
	if err != nil {
		return nil, err
	}

	// 添加群主（角色为 owner）
	_, err = tx.Exec(ctx, `
		INSERT INTO conversation_participants (id, conversation_id, user_id, role, created_at)
		VALUES ($1, $2, $3, 'owner', $4)
	`, uuid.New(), conversationID, ownerID, now)
	if err != nil {
		return nil, err
	}

	// 添加其他成员（角色为 member）
	for _, memberID := range memberIDs {
		if memberID == ownerID {
			continue // 跳过群主
		}
		
		_, err = tx.Exec(ctx, `
			INSERT INTO conversation_participants (id, conversation_id, user_id, role, created_at)
			VALUES ($1, $2, $3, 'member', $4)
		`, uuid.New(), conversationID, memberID, now)
		if err != nil {
			return nil, err
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, err
	}

	return &models.Conversation{
		ID:        conversationID,
		Type:      "group",
		Mode:      "human",
		Name:      name,
		Avatar:    avatar,
		OwnerID:   &ownerID,
		CreatedAt: now,
		UpdatedAt: now,
	}, nil
}

// GetGroupMembers 获取群成员列表
func GetGroupMembers(ctx context.Context, conversationID uuid.UUID) ([]map[string]interface{}, error) {
	query := `
		SELECT cp.user_id, cp.role, cp.nickname, u.nickname as user_nickname, u.avatar
		FROM conversation_participants cp
		JOIN users u ON cp.user_id = u.id
		WHERE cp.conversation_id = $1
		ORDER BY 
			CASE cp.role 
				WHEN 'owner' THEN 1 
				WHEN 'admin' THEN 2 
				ELSE 3 
			END,
			cp.created_at
	`
	
	rows, err := database.Pool.Query(ctx, query, conversationID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	members := make([]map[string]interface{}, 0)
	for rows.Next() {
		var (
			userID       uuid.UUID
			role         string
			nickname     *string
			userNickname string
			avatar       *string
		)
		
		if err := rows.Scan(&userID, &role, &nickname, &userNickname, &avatar); err != nil {
			return nil, err
		}

		member := map[string]interface{}{
			"user_id": userID.String(),
			"role":    role,
			"nickname": nickname,
		}
		if userNickname != "" {
			member["user_nickname"] = userNickname
		}
		if avatar != nil {
			member["avatar"] = *avatar
		}
		members = append(members, member)
	}

	return members, nil
}

// AddGroupMembers 添加群成员
func AddGroupMembers(ctx context.Context, conversationID uuid.UUID, userIDs []uuid.UUID) error {
	now := time.Now()
	
	for _, userID := range userIDs {
		// 检查是否已经是成员
		var exists bool
		err := database.Pool.QueryRow(ctx, `
			SELECT EXISTS(
				SELECT 1 FROM conversation_participants 
				WHERE conversation_id = $1 AND user_id = $2
			)
		`, conversationID, userID).Scan(&exists)
		if err != nil {
			return err
		}
		
		if exists {
			continue // 跳过已存在的成员
		}

		_, err = database.Pool.Exec(ctx, `
			INSERT INTO conversation_participants (id, conversation_id, user_id, role, created_at)
			VALUES ($1, $2, $3, 'member', $4)
		`, uuid.New(), conversationID, userID, now)
		if err != nil {
			return err
		}
	}

	return nil
}

// RemoveGroupMember 移除群成员
func RemoveGroupMember(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) error {
	result, err := database.Pool.Exec(ctx, `
		DELETE FROM conversation_participants 
		WHERE conversation_id = $1 AND user_id = $2 AND role != 'owner'
	`, conversationID, userID)
	if err != nil {
		return err
	}

	if result.RowsAffected() == 0 {
		return errors.New("member not found or cannot remove owner")
	}

	return nil
}

// QuitGroup 退出群聊
func QuitGroup(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) error {
	// 检查是否是群主
	var role string
	err := database.Pool.QueryRow(ctx, `
		SELECT role FROM conversation_participants 
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, userID).Scan(&role)
	if err != nil {
		return err
	}

	if role == "owner" {
		return errors.New("owner cannot quit, please dissolve the group instead")
	}

	_, err = database.Pool.Exec(ctx, `
		DELETE FROM conversation_participants 
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, userID)
	
	return err
}

// DissolveGroup 解散群聊
func DissolveGroup(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) error {
	// 检查是否是群主
	var ownerID uuid.UUID
	err := database.Pool.QueryRow(ctx, `
		SELECT owner_id FROM conversations WHERE id = $1
	`, conversationID).Scan(&ownerID)
	if err != nil {
		return err
	}

	if ownerID != userID {
		return errors.New("only owner can dissolve the group")
	}

	// 删除会话（级联删除参与者和消息）
	_, err = database.Pool.Exec(ctx, `
		DELETE FROM conversations WHERE id = $1
	`, conversationID)
	
	return err
}

// IsGroupOwner 检查是否是群主
func IsGroupOwner(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) (bool, error) {
	var ownerID uuid.UUID
	err := database.Pool.QueryRow(ctx, `
		SELECT owner_id FROM conversations WHERE id = $1 AND type = 'group'
	`, conversationID).Scan(&ownerID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return false, nil
		}
		return false, err
	}

	return ownerID == userID, nil
}

// IsGroupMember 检查是否是群成员
func IsGroupMember(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) (bool, error) {
	var exists bool
	err := database.Pool.QueryRow(ctx, `
		SELECT EXISTS(
			SELECT 1 FROM conversation_participants 
			WHERE conversation_id = $1 AND user_id = $2
		)
	`, conversationID, userID).Scan(&exists)
	
	return exists, err
}

// UpdateGroupInfo 更新群信息
func UpdateGroupInfo(ctx context.Context, conversationID uuid.UUID, name string, avatar string) error {
	now := time.Now()
	
	_, err := database.Pool.Exec(ctx, `
		UPDATE conversations 
		SET name = $1, avatar = $2, updated_at = $3
		WHERE id = $4 AND type = 'group'
	`, name, avatar, now, conversationID)
	
	return err
}
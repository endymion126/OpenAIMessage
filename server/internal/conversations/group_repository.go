package conversations

import (
	"context"
	"errors"
	"log"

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

	// 生成群聊 ID
	conversationID := uuid.New()

	// 创建群聊会话
	_, err := database.Pool.Exec(ctx, `
		INSERT INTO conversations (id, type, name, avatar, owner_id, created_at, updated_at)
		VALUES ($1, 'group', $2, $3, $4, NOW(), NOW())
	`, conversationID, name, avatar, ownerID)
	if err != nil {
		log.Printf("[CreateGroup] 创建会话失败: %v", err)
		return nil, err
	}

	// 添加群主为成员（角色为 owner）
	_, err = database.Pool.Exec(ctx, `
		INSERT INTO conversation_participants (conversation_id, user_id, role, joined_at)
		VALUES ($1, $2, 'owner', NOW())
	`, conversationID, ownerID)
	if err != nil {
		log.Printf("[CreateGroup] 添加群主失败: %v", err)
		return nil, err
	}

	// 添加其他成员
	for _, memberID := range memberIDs {
		_, err = database.Pool.Exec(ctx, `
			INSERT INTO conversation_participants (conversation_id, user_id, role, joined_at)
			VALUES ($1, $2, 'member', NOW())
		`, conversationID, memberID)
		if err != nil {
			log.Printf("[CreateGroup] 添加成员 %s 失败: %v", memberID, err)
			return nil, err
		}
	}

	// 返回创建的群聊
	var conv models.Conversation
	err = database.Pool.QueryRow(ctx, `
		SELECT id, type, name, avatar, owner_id, created_at, updated_at
		FROM conversations WHERE id = $1
	`, conversationID).Scan(
		&conv.ID, &conv.Type, &conv.Name, &conv.Avatar, &conv.OwnerID, &conv.CreatedAt, &conv.UpdatedAt,
	)
	if err != nil {
		return nil, err
	}

	log.Printf("[CreateGroup] 群聊创建成功: id=%s", conv.ID)
	return &conv, nil
}

// GetGroupMembers 获取群成员列表
func GetGroupMembers(ctx context.Context, conversationID uuid.UUID) ([]models.ConversationParticipant, error) {
	rows, err := database.Pool.Query(ctx, `
		SELECT cp.conversation_id, cp.user_id, cp.role, cp.joined_at, u.nickname, u.avatar
		FROM conversation_participants cp
		JOIN users u ON cp.user_id = u.id
		WHERE cp.conversation_id = $1
		ORDER BY 
			CASE cp.role 
				WHEN 'owner' THEN 1 
				WHEN 'admin' THEN 2 
				ELSE 3 
			END,
			cp.joined_at ASC
	`, conversationID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var participants []models.ConversationParticipant
	for rows.Next() {
		var p models.ConversationParticipant
		err := rows.Scan(
			&p.ConversationID, &p.UserID, &p.Role, &p.JoinedAt,
			&p.Nickname, &p.Avatar,
		)
		if err != nil {
			return nil, err
		}
		participants = append(participants, p)
	}

	return participants, nil
}

// AddGroupMembers 添加群成员
func AddGroupMembers(ctx context.Context, conversationID uuid.UUID, operatorID uuid.UUID, memberIDs []uuid.UUID) error {
	// 检查操作者是否是群主或管理员
	var role string
	err := database.Pool.QueryRow(ctx, `
		SELECT role FROM conversation_participants
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, operatorID).Scan(&role)
	if err != nil {
		return errors.New("not a group member")
	}

	if role != "owner" && role != "admin" {
		return errors.New("only owner or admin can add members")
	}

	// 添加新成员
	for _, memberID := range memberIDs {
		// 检查是否已是成员
		var exists bool
		err := database.Pool.QueryRow(ctx, `
			SELECT EXISTS(
				SELECT 1 FROM conversation_participants
				WHERE conversation_id = $1 AND user_id = $2
			)
		`, conversationID, memberID).Scan(&exists)
		if err != nil {
			return err
		}
		if exists {
			continue // 跳过已存在的成员
		}

		_, err = database.Pool.Exec(ctx, `
			INSERT INTO conversation_participants (conversation_id, user_id, role, joined_at)
			VALUES ($1, $2, 'member', NOW())
		`, conversationID, memberID)
		if err != nil {
			return err
		}
	}

	return nil
}

// RemoveGroupMember 移除群成员
func RemoveGroupMember(ctx context.Context, conversationID uuid.UUID, operatorID uuid.UUID, targetUserID uuid.UUID) error {
	// 检查操作者权限
	var operatorRole string
	err := database.Pool.QueryRow(ctx, `
		SELECT role FROM conversation_participants
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, operatorID).Scan(&operatorRole)
	if err != nil {
		return errors.New("not a group member")
	}

	// 检查目标用户权限
	var targetRole string
	err = database.Pool.QueryRow(ctx, `
		SELECT role FROM conversation_participants
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, targetUserID).Scan(&targetRole)
	if err != nil {
		return errors.New("target user not in group")
	}

	// 权限检查：只有群主可以移除任何人，管理员只能移除普通成员
	if operatorRole == "owner" {
		// 群主可以移除任何人（包括自己和副群主）
	} else if operatorRole == "admin" {
		if targetRole == "owner" || targetRole == "admin" {
			return errors.New("cannot remove owner or admin")
		}
	} else {
		return errors.New("no permission to remove member")
	}

	// 不能移除群主（除非群主自己退群）
	if targetRole == "owner" && operatorID != targetUserID {
		return errors.New("cannot remove owner")
	}

	// 删除成员
	result, err := database.Pool.Exec(ctx, `
		DELETE FROM conversation_participants
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, targetUserID)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return errors.New("member not found")
	}

	return nil
}

// QuitGroup 退出群聊
func QuitGroup(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) error {
	// 检查用户角色
	var role string
	err := database.Pool.QueryRow(ctx, `
		SELECT role FROM conversation_participants
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, userID).Scan(&role)
	if err != nil {
		return errors.New("not a group member")
	}

	// 群主不能退群，只能解散群
	if role == "owner" {
		return errors.New("owner cannot quit, please dissolve the group instead")
	}

	// 删除成员记录
	result, err := database.Pool.Exec(ctx, `
		DELETE FROM conversation_participants
		WHERE conversation_id = $1 AND user_id = $2
	`, conversationID, userID)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return errors.New("not a group member")
	}

	return nil
}

// DissolveGroup 解散群聊
func DissolveGroup(ctx context.Context, conversationID uuid.UUID, ownerID uuid.UUID) error {
	// 验证群主身份并删除群聊
	result, err := database.Pool.Exec(ctx, `
		DELETE FROM conversations 
		WHERE id = $1 AND type = 'group' AND owner_id = $2
	`, conversationID, ownerID)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return errors.New("group not found or not owner")
	}
	return nil
}

// UpdateGroupInfo 更新群聊信息（仅群主可操作）
func UpdateGroupInfo(ctx context.Context, conversationID uuid.UUID, ownerID uuid.UUID, name string, avatar string) error {
	result, err := database.Pool.Exec(ctx, `
		UPDATE conversations 
		SET name = $1, avatar = $2, updated_at = NOW()
		WHERE id = $3 AND type = 'group' AND owner_id = $4
	`, name, avatar, conversationID, ownerID)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return errors.New("group not found or not owner")
	}
	return nil
}

// IsGroupOwner 检查是否是群主
func IsGroupOwner(ctx context.Context, conversationID uuid.UUID, userID uuid.UUID) (bool, error) {
	var ownerID uuid.UUID
	err := database.Pool.QueryRow(ctx, `
		SELECT owner_id FROM conversations WHERE id = $1 AND type = 'group'
	`, conversationID).Scan(&ownerID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return false, errors.New("group not found")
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
	if err != nil {
		return false, err
	}
	return exists, nil
}

// GetGroupMemberCount 获取群成员数量
func GetGroupMemberCount(ctx context.Context, conversationID uuid.UUID) (int, error) {
	var count int
	err := database.Pool.QueryRow(ctx, `
		SELECT COUNT(*) FROM conversation_participants WHERE conversation_id = $1
	`, conversationID).Scan(&count)
	if err != nil {
		return 0, err
	}
	return count, nil
}
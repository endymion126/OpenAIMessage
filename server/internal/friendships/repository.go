package friendships

import (
	"context"
	"errors"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	"aimessage/pkg/database"
)

var (
	ErrFriendRequestNotFound = errors.New("friend request not found")
	ErrAlreadyFriends         = errors.New("already friends")
	ErrRequestPending         = errors.New("request already pending")
)

// SearchUsers 搜索用户（通过手机号或昵称）
func SearchUsers(ctx context.Context, query, currentUserID string) ([]map[string]interface{}, error) {
	uid, err := uuid.Parse(currentUserID)
	if err != nil {
		return nil, err
	}

	searchQuery := `
		SELECT id, nickname, avatar, phone
		FROM users
		WHERE (phone LIKE $1 OR nickname LIKE $1)
		  AND id != $2
		  AND status = 'active'
		LIMIT 20
	`
	rows, err := database.Pool.Query(ctx, searchQuery, "%"+query+"%", uid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var users []map[string]interface{}
	for rows.Next() {
		var (
			id       uuid.UUID
			nickname string
			avatar   *string
			phone    string
		)
		if err := rows.Scan(&id, &nickname, &avatar, &phone); err != nil {
			return nil, err
		}

		user := map[string]interface{}{
			"id":       id.String(),
			"nickname": nickname,
		}
		if avatar != nil {
			user["avatar"] = *avatar
		}
		users = append(users, user)
	}

	return users, nil
}

// SendFriendRequest 发送好友申请
func SendFriendRequest(ctx context.Context, userID, friendID uuid.UUID, message string) (uuid.UUID, error) {
	// 检查是否已经是好友
	var alreadyFriends bool
	err := database.Pool.QueryRow(ctx,
		`SELECT EXISTS(SELECT 1 FROM friendships WHERE user_id = $1 AND friend_id = $2 AND status = 'accepted')`,
		userID, friendID,
	).Scan(&alreadyFriends)
	if err != nil {
		return uuid.Nil, err
	}
	if alreadyFriends {
		return uuid.Nil, ErrAlreadyFriends
	}

	// 检查是否有待处理的申请
	var pendingRequest bool
	err = database.Pool.QueryRow(ctx,
		`SELECT EXISTS(SELECT 1 FROM friendships WHERE user_id = $1 AND friend_id = $2 AND status = 'pending')`,
		userID, friendID,
	).Scan(&pendingRequest)
	if err != nil {
		return uuid.Nil, err
	}
	if pendingRequest {
		return uuid.Nil, ErrRequestPending
	}

	// 检查对方是否已发送申请
	var reversePending bool
	err = database.Pool.QueryRow(ctx,
		`SELECT EXISTS(SELECT 1 FROM friendships WHERE user_id = $1 AND friend_id = $2 AND status = 'pending')`,
		friendID, userID,
	).Scan(&reversePending)
	if err != nil {
		return uuid.Nil, err
	}

	requestID := uuid.New()
	now := time.Now()

	if reversePending {
		// 对方已发送申请，直接建立好友关系
		tx, err := database.Pool.Begin(ctx)
		if err != nil {
			return uuid.Nil, err
		}
		defer tx.Rollback(ctx)

		// 获取对方的请求ID
		var reverseRequestID uuid.UUID
		err = tx.QueryRow(ctx,
			`SELECT id FROM friendships WHERE user_id = $1 AND friend_id = $2 AND status = 'pending'`,
			friendID, userID,
		).Scan(&reverseRequestID)
		if err != nil {
			return uuid.Nil, err
		}

		// 更新对方的申请为已接受
		_, err = tx.Exec(ctx,
			`UPDATE friendships SET status = 'accepted', updated_at = $1 WHERE user_id = $2 AND friend_id = $3`,
			now, friendID, userID,
		)
		if err != nil {
			return uuid.Nil, err
		}

		// 创建新的好友关系
		_, err = tx.Exec(ctx,
			`INSERT INTO friendships (id, user_id, friend_id, status, created_at, updated_at) VALUES ($1, $2, $3, 'accepted', $4, $4)`,
			requestID, userID, friendID, now,
		)
		if err != nil {
			return uuid.Nil, err
		}

		if err := tx.Commit(ctx); err != nil {
			return uuid.Nil, err
		}

		// 返回特殊标记，表示自动接受
		return reverseRequestID, nil
	}

	// 创建好友申请
	query := `
		INSERT INTO friendships (id, user_id, friend_id, status, created_at, updated_at)
		VALUES ($1, $2, $3, 'pending', $4, $4)
		RETURNING id
	`
	err = database.Pool.QueryRow(ctx, query, requestID, userID, friendID, now).Scan(&requestID)
	if err != nil {
		return uuid.Nil, err
	}

	return requestID, nil
}

// ListFriendRequests 获取好友申请列表
func ListFriendRequests(ctx context.Context, userID uuid.UUID) ([]map[string]interface{}, error) {
	query := `
		SELECT f.id, f.user_id, u.nickname, u.avatar, f.created_at
		FROM friendships f
		JOIN users u ON f.user_id = u.id
		WHERE f.friend_id = $1 AND f.status = 'pending'
		ORDER BY f.created_at DESC
	`
	rows, err := database.Pool.Query(ctx, query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	// 初始化为空数组，避免返回 null
	requests := make([]map[string]interface{}, 0)
	for rows.Next() {
		var (
			id        uuid.UUID
			userID    uuid.UUID
			nickname  string
			avatar    *string
			createdAt time.Time
		)
		if err := rows.Scan(&id, &userID, &nickname, &avatar, &createdAt); err != nil {
			return nil, err
		}

		req := map[string]interface{}{
			"id":         id.String(),
			"user_id":    userID.String(),
			"nickname":   nickname,
			"created_at": createdAt,
		}
		if avatar != nil {
			req["avatar"] = *avatar
		}
		requests = append(requests, req)
	}

	return requests, nil
}

// AcceptFriendRequest 接受好友申请
func AcceptFriendRequest(ctx context.Context, requestID, userID uuid.UUID) (uuid.UUID, error) {
	tx, err := database.Pool.Begin(ctx)
	if err != nil {
		return uuid.Nil, err
	}
	defer tx.Rollback(ctx)

	// 获取申请信息
	var friendID uuid.UUID
	err = tx.QueryRow(ctx,
		`SELECT user_id FROM friendships WHERE id = $1 AND friend_id = $2 AND status = 'pending'`,
		requestID, userID,
	).Scan(&friendID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return uuid.Nil, ErrFriendRequestNotFound
		}
		return uuid.Nil, err
	}

	now := time.Now()

	// 更新申请状态
	_, err = tx.Exec(ctx,
		`UPDATE friendships SET status = 'accepted', updated_at = $1 WHERE id = $2`,
		now, requestID,
	)
	if err != nil {
		return uuid.Nil, err
	}

	// 创建反向好友关系
	friendshipID := uuid.New()
	_, err = tx.Exec(ctx,
		`INSERT INTO friendships (id, user_id, friend_id, status, created_at, updated_at) VALUES ($1, $2, $3, 'accepted', $4, $4)`,
		friendshipID, userID, friendID, now,
	)
	if err != nil {
		return uuid.Nil, err
	}

	if err := tx.Commit(ctx); err != nil {
		return uuid.Nil, err
	}

	return friendshipID, nil
}

// RejectFriendRequest 拒绝好友申请
func RejectFriendRequest(ctx context.Context, requestID, userID uuid.UUID) error {
	result, err := database.Pool.Exec(ctx,
		`UPDATE friendships SET status = 'rejected', updated_at = NOW() WHERE id = $1 AND friend_id = $2 AND status = 'pending'`,
		requestID, userID,
	)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return ErrFriendRequestNotFound
	}
	return nil
}

// ListFriends 获取好友列表
func ListFriends(ctx context.Context, userID uuid.UUID) ([]map[string]interface{}, error) {
	query := `
		SELECT f.id, f.friend_id, u.nickname, u.avatar, f.alias, f.created_at
		FROM friendships f
		JOIN users u ON f.friend_id = u.id
		WHERE f.user_id = $1 AND f.status = 'accepted'
		ORDER BY f.created_at DESC
	`
	rows, err := database.Pool.Query(ctx, query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var friends []map[string]interface{}
	for rows.Next() {
		var (
			id        uuid.UUID
			friendID  uuid.UUID
			nickname  string
			avatar    *string
			alias     *string
			createdAt time.Time
		)
		if err := rows.Scan(&id, &friendID, &nickname, &avatar, &alias, &createdAt); err != nil {
			return nil, err
		}

		friend := map[string]interface{}{
			"id":         id.String(),
			"friend_id":  friendID.String(),
			"nickname":   nickname,
			"created_at": createdAt,
		}
		if avatar != nil {
			friend["avatar"] = *avatar
		}
		if alias != nil {
			friend["alias"] = *alias
		}
		friends = append(friends, friend)
	}

	return friends, nil
}

// UpdateFriendAlias 更新好友备注
func UpdateFriendAlias(ctx context.Context, userID, friendID uuid.UUID, alias string) error {
	_, err := database.Pool.Exec(ctx,
		`UPDATE friendships SET alias = $3, updated_at = NOW() WHERE user_id = $1 AND friend_id = $2`,
		userID, friendID, alias,
	)
	return err
}

// DeleteFriend 删除好友
func DeleteFriend(ctx context.Context, userID, friendID uuid.UUID) error {
	tx, err := database.Pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)

	// 删除双向好友关系
	_, err = tx.Exec(ctx,
		`DELETE FROM friendships WHERE (user_id = $1 AND friend_id = $2) OR (user_id = $2 AND friend_id = $1)`,
		userID, friendID,
	)
	if err != nil {
		return err
	}

	return tx.Commit(ctx)
}
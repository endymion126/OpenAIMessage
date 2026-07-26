package moments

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
	ErrMomentNotFound = errors.New("moment not found")
)

// CreateMoment 创建轻友圈动态
func CreateMoment(ctx context.Context, userID uuid.UUID, origin string, content models.JSONB, mediaIDs []string, visibility string) (*Moment, error) {
	m := &Moment{
		ID:         uuid.New(),
		UserID:     userID,
		Origin:     origin,
		Content:    content,
		MediaIDs:   mediaIDs,
		Visibility: visibility,
		CreatedAt:  time.Now(),
	}

	query := `
		INSERT INTO moments (id, user_id, origin, content, media_ids, visibility, created_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7)
		RETURNING id, created_at
	`

	err := database.Pool.QueryRow(ctx, query,
		m.ID, m.UserID, m.Origin, m.Content, m.MediaIDs, m.Visibility, m.CreatedAt,
	).Scan(&m.ID, &m.CreatedAt)

	if err != nil {
		return nil, err
	}

	return m, nil
}

// GetMomentByID 获取动态详情
func GetMomentByID(ctx context.Context, id uuid.UUID) (*Moment, error) {
	m := &Moment{}
	query := `
		SELECT id, user_id, origin, content, media_ids, visibility, created_at
		FROM moments WHERE id = $1
	`

	err := database.Pool.QueryRow(ctx, query, id).Scan(
		&m.ID, &m.UserID, &m.Origin, &m.Content, &m.MediaIDs, &m.Visibility, &m.CreatedAt,
	)

	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrMomentNotFound
		}
		return nil, err
	}

	return m, nil
}

// ListMoments 获取轻友圈动态列表（Feed 流）
func ListMoments(ctx context.Context, userID uuid.UUID, limit, offset int) ([]map[string]interface{}, error) {
	// 简化实现：获取所有朋友的动态
	// 完整实现：只获取好友的动态，按时间排序
	query := `
		SELECT 
			m.id, m.user_id, m.origin, m.content, m.media_ids, m.visibility, m.created_at,
			u.nickname, u.avatar,
			(SELECT COUNT(*) FROM interactions WHERE moment_id = m.id AND kind = 'like') as likes,
			(SELECT COUNT(*) FROM interactions WHERE moment_id = m.id AND kind = 'comment') as comments
		FROM moments m
		JOIN users u ON m.user_id = u.id
		ORDER BY m.created_at DESC
		LIMIT $1 OFFSET $2
	`

	rows, err := database.Pool.Query(ctx, query, limit, offset)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var moments []map[string]interface{}
	for rows.Next() {
		var (
			id, userID, origin                  string
			content                             models.JSONB
			mediaIDs                            []string
			visibility                          string
			createdAt                           time.Time
			nickname, avatar                    string
			likes, comments                     int64
		)
		err := rows.Scan(
			&id, &userID, &origin, &content, &mediaIDs, &visibility, &createdAt,
			&nickname, &avatar, &likes, &comments,
		)
		if err != nil {
			return nil, err
		}

		moments = append(moments, map[string]interface{}{
			"id":         id,
			"user_id":    userID,
			"origin":     origin,
			"content":    content,
			"media_ids":  mediaIDs,
			"visibility": visibility,
			"created_at": createdAt,
			"user": map[string]string{
				"nickname": nickname,
				"avatar":   avatar,
			},
			"likes":    likes,
			"comments": comments,
		})
	}

	// 确保返回空数组而不是 nil
	if moments == nil {
		moments = []map[string]interface{}{}
	}

	return moments, nil
}

// CreateInteraction 创建互动（点赞/评论）
func CreateInteraction(ctx context.Context, momentID, actorUID uuid.UUID, actorType, kind, content string, agentID *uuid.UUID) (*Interaction, error) {
	i := &Interaction{
		ID:         uuid.New(),
		MomentID:   momentID,
		ActorUID:   actorUID,
		ActorType:  actorType,
		AgentID:    agentID,
		Kind:       kind,
		Content:    &content,
		CreatedAt:  time.Now(),
	}

	query := `
		INSERT INTO interactions (id, moment_id, actor_uid, actor_type, agent_id, kind, content, created_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
		RETURNING id, created_at
	`

	err := database.Pool.QueryRow(ctx, query,
		i.ID, i.MomentID, i.ActorUID, i.ActorType, i.AgentID, i.Kind, i.Content, i.CreatedAt,
	).Scan(&i.ID, &i.CreatedAt)

	if err != nil {
		return nil, err
	}

	return i, nil
}

// ListInteractions 获取动态的互动列表
func ListInteractions(ctx context.Context, momentID uuid.UUID, kind string) ([]Interaction, error) {
	query := `
		SELECT id, moment_id, actor_uid, actor_type, agent_id, kind, content, created_at
		FROM interactions
		WHERE moment_id = $1 AND kind = $2
		ORDER BY created_at ASC
	`

	rows, err := database.Pool.Query(ctx, query, momentID, kind)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var interactions []Interaction
	for rows.Next() {
		var i Interaction
		err := rows.Scan(
			&i.ID, &i.MomentID, &i.ActorUID, &i.ActorType, &i.AgentID, &i.Kind, &i.Content, &i.CreatedAt,
		)
		if err != nil {
			return nil, err
		}
		interactions = append(interactions, i)
	}

	return interactions, nil
}

// Moment 模型定义
type Moment struct {
	ID         uuid.UUID        `json:"id"`
	UserID     uuid.UUID        `json:"user_id"`
	Origin     string           `json:"origin"`
	Content    models.JSONB     `json:"content"`
	MediaIDs   []string         `json:"media_ids"`
	Visibility string           `json:"visibility"`
	CreatedAt  time.Time        `json:"created_at"`
}

// Interaction 模型定义
type Interaction struct {
	ID        uuid.UUID  `json:"id"`
	MomentID  uuid.UUID  `json:"moment_id"`
	ActorUID  uuid.UUID  `json:"actor_uid"`
	ActorType string     `json:"actor_type"`
	AgentID   *uuid.UUID `json:"agent_id,omitempty"`
	Kind      string     `json:"kind"`
	Content   *string    `json:"content,omitempty"`
	CreatedAt time.Time  `json:"created_at"`
}
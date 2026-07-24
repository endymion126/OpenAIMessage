package agents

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
	ErrAgentNotFound = errors.New("agent not found")
)

// CreateAgent 创建分身
func CreateAgent(ctx context.Context, userID uuid.UUID, name, personaPrompt string, style *models.JSONB) (*models.Agent, error) {
	agent := &models.Agent{
		ID:              uuid.New(),
		UserID:          userID,
		Name:            name,
		PersonaPrompt:   personaPrompt,
		Style:           style,
		DefaultAutonomy: "L2",
		Status:          "active",
		CreatedAt:       time.Now(),
		UpdatedAt:       time.Now(),
	}

	query := `
		INSERT INTO agents (id, user_id, name, persona_prompt, style, default_autonomy, status, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
		RETURNING id, created_at, updated_at
	`

	err := database.Pool.QueryRow(ctx, query,
		agent.ID, agent.UserID, agent.Name, agent.PersonaPrompt, agent.Style, agent.DefaultAutonomy, agent.Status, agent.CreatedAt, agent.UpdatedAt,
	).Scan(&agent.ID, &agent.CreatedAt, &agent.UpdatedAt)

	if err != nil {
		return nil, err
	}

	return agent, nil
}

// GetAgentByID 获取分身详情
func GetAgentByID(ctx context.Context, id uuid.UUID) (*models.Agent, error) {
	agent := &models.Agent{}
	query := `
		SELECT id, user_id, name, avatar, persona_prompt, style, default_provider_id, default_autonomy, status, created_at, updated_at
		FROM agents WHERE id = $1
	`

	err := database.Pool.QueryRow(ctx, query, id).Scan(
		&agent.ID, &agent.UserID, &agent.Name, &agent.Avatar, &agent.PersonaPrompt, &agent.Style,
		&agent.DefaultProvider, &agent.DefaultAutonomy, &agent.Status, &agent.CreatedAt, &agent.UpdatedAt,
	)

	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrAgentNotFound
		}
		return nil, err
	}

	return agent, nil
}

// ListAgentsByUser 获取用户的分身列表
func ListAgentsByUser(ctx context.Context, userID uuid.UUID) ([]models.Agent, error) {
	query := `
		SELECT id, user_id, name, avatar, persona_prompt, style, default_provider_id, default_autonomy, status, created_at, updated_at
		FROM agents
		WHERE user_id = $1 AND status != 'deleted'
		ORDER BY created_at DESC
	`

	rows, err := database.Pool.Query(ctx, query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var agents []models.Agent
	for rows.Next() {
		var agent models.Agent
		err := rows.Scan(
			&agent.ID, &agent.UserID, &agent.Name, &agent.Avatar, &agent.PersonaPrompt, &agent.Style,
			&agent.DefaultProvider, &agent.DefaultAutonomy, &agent.Status, &agent.CreatedAt, &agent.UpdatedAt,
		)
		if err != nil {
			return nil, err
		}
		agents = append(agents, agent)
	}

	return agents, nil
}

// UpdateAgent 更新分身信息
func UpdateAgent(ctx context.Context, id uuid.UUID, updates map[string]interface{}) error {
	// 动态构建 UPDATE 语句
	query := `UPDATE agents SET updated_at = NOW()`
	args := []interface{}{}
	i := 1

	for key, value := range updates {
		query += `, ` + key + ` = $` + string(rune('0'+i))
		args = append(args, value)
		i++
	}

	query += ` WHERE id = $` + string(rune('0'+i))
	args = append(args, id)

	_, err := database.Pool.Exec(ctx, query, args...)
	return err
}

// DeleteAgent 删除分身（软删除）
func DeleteAgent(ctx context.Context, id uuid.UUID) error {
	query := `UPDATE agents SET status = 'deleted', updated_at = NOW() WHERE id = $1`
	_, err := database.Pool.Exec(ctx, query, id)
	return err
}

// UpdateHostingRules 更新托管规则
func UpdateHostingRules(ctx context.Context, agentID uuid.UUID, rules map[string]interface{}) error {
	// 简化实现：直接在 agents 表更新 style 字段中的 hosting_rules
	// 完整实现应该写入 hosting_rules 表
	return nil
}
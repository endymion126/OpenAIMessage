package ai_configs

import (
	"context"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"aimessage/pkg/database"
	"aimessage/pkg/models"
)

// Repository AI配置Repository
type Repository struct{}

// NewRepository 创建Repository
func NewRepository() *Repository {
	return &Repository{}
}

// Create 创建AI配置
func (r *Repository) Create(ctx context.Context, config *models.UserAIConfig) error {
	query := `
		INSERT INTO user_ai_configs (user_id, provider_id, base_url, chat_model, vision_model, summary_model)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id, created_at, updated_at
	`
	
	return database.Pool.QueryRow(ctx, query,
		config.UserID,
		config.ProviderID,
		config.BaseURL,
		config.ChatModel,
		config.VisionModel,
		config.SummaryModel,
	).Scan(&config.ID, &config.CreatedAt, &config.UpdatedAt)
}

// GetByUserID 获取用户所有AI配置
func (r *Repository) GetByUserID(ctx context.Context, userID uuid.UUID) ([]*models.UserAIConfig, error) {
	query := `
		SELECT id, user_id, provider_id, base_url, chat_model, vision_model, summary_model, created_at, updated_at
		FROM user_ai_configs
		WHERE user_id = $1
		ORDER BY created_at DESC
	`
	
	rows, err := database.Pool.Query(ctx, query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	
	var configs []*models.UserAIConfig
	for rows.Next() {
		config := &models.UserAIConfig{}
		err := rows.Scan(
			&config.ID,
			&config.UserID,
			&config.ProviderID,
			&config.BaseURL,
			&config.ChatModel,
			&config.VisionModel,
			&config.SummaryModel,
			&config.CreatedAt,
			&config.UpdatedAt,
		)
		if err != nil {
			return nil, err
		}
		configs = append(configs, config)
	}
	
	return configs, nil
}

// GetByUserIDAndProvider 获取用户指定供应商的配置
func (r *Repository) GetByUserIDAndProvider(ctx context.Context, userID uuid.UUID, providerID string) (*models.UserAIConfig, error) {
	query := `
		SELECT id, user_id, provider_id, base_url, chat_model, vision_model, summary_model, created_at, updated_at
		FROM user_ai_configs
		WHERE user_id = $1 AND provider_id = $2
	`
	
	config := &models.UserAIConfig{}
	err := database.Pool.QueryRow(ctx, query, userID, providerID).Scan(
		&config.ID,
		&config.UserID,
		&config.ProviderID,
		&config.BaseURL,
		&config.ChatModel,
		&config.VisionModel,
		&config.SummaryModel,
		&config.CreatedAt,
		&config.UpdatedAt,
	)
	
	if err == pgx.ErrNoRows {
		return nil, nil
	}
	
	if err != nil {
		return nil, err
	}
	
	return config, nil
}

// Update 更新AI配置
func (r *Repository) Update(ctx context.Context, id uuid.UUID, baseURL, chatModel, visionModel, summaryModel string) (*models.UserAIConfig, error) {
	query := `
		UPDATE user_ai_configs
		SET 
			base_url = COALESCE($2, base_url),
			chat_model = COALESCE($3, chat_model),
			vision_model = COALESCE($4, vision_model),
			summary_model = COALESCE($5, summary_model),
			updated_at = $6
		WHERE id = $1
		RETURNING user_id, provider_id, created_at
	`
	
	config := &models.UserAIConfig{
		ID:           id,
		BaseURL:      baseURL,
		ChatModel:    chatModel,
		VisionModel:  visionModel,
		SummaryModel: summaryModel,
		UpdatedAt:    time.Now(),
	}
	
	err := database.Pool.QueryRow(ctx, query,
		id,
		&baseURL,
		&chatModel,
		&visionModel,
		&summaryModel,
		config.UpdatedAt,
	).Scan(&config.UserID, &config.ProviderID, &config.CreatedAt)
	
	if err != nil {
		return nil, err
	}
	
	return config, nil
}

// Upsert 创建或更新AI配置
func (r *Repository) Upsert(ctx context.Context, config *models.UserAIConfig) error {
	query := `
		INSERT INTO user_ai_configs (user_id, provider_id, base_url, chat_model, vision_model, summary_model)
		VALUES ($1, $2, $3, $4, $5, $6)
		ON CONFLICT (user_id, provider_id) DO UPDATE SET
			base_url = EXCLUDED.base_url,
			chat_model = EXCLUDED.chat_model,
			vision_model = EXCLUDED.vision_model,
			summary_model = EXCLUDED.summary_model,
			updated_at = NOW()
		RETURNING id, created_at, updated_at
	`
	
	return database.Pool.QueryRow(ctx, query,
		config.UserID,
		config.ProviderID,
		config.BaseURL,
		config.ChatModel,
		config.VisionModel,
		config.SummaryModel,
	).Scan(&config.ID, &config.CreatedAt, &config.UpdatedAt)
}

// Delete 删除AI配置
func (r *Repository) Delete(ctx context.Context, id uuid.UUID) error {
	query := `DELETE FROM user_ai_configs WHERE id = $1`
	_, err := database.Pool.Exec(ctx, query, id)
	return err
}
package providers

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
	ErrProviderNotFound = errors.New("provider not found")
)

// CreateProvider 创建供应商配置
func CreateProvider(ctx context.Context, userID uuid.UUID, provider, encKeyBlob string, baseURL, label, purposeDefault *string) (*models.Provider, error) {
	p := &models.Provider{
		ID:             uuid.New(),
		UserID:         userID,
		Provider:       provider,
		EncKeyBlob:     encKeyBlob,
		BaseURL:        baseURL,
		Label:          label,
		PurposeDefault: purposeDefault,
		Status:         "active",
		CreatedAt:      time.Now(),
		UpdatedAt:      time.Now(),
	}

	query := `
		INSERT INTO providers (id, user_id, provider, enc_key_blob, base_url, label, purpose_default, status, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
		RETURNING id, created_at, updated_at
	`

	err := database.Pool.QueryRow(ctx, query,
		p.ID, p.UserID, p.Provider, p.EncKeyBlob, p.BaseURL, p.Label, p.PurposeDefault, p.Status, p.CreatedAt, p.UpdatedAt,
	).Scan(&p.ID, &p.CreatedAt, &p.UpdatedAt)

	if err != nil {
		return nil, err
	}

	return p, nil
}

// GetProviderByID 获取供应商配置
func GetProviderByID(ctx context.Context, id uuid.UUID) (*models.Provider, error) {
	p := &models.Provider{}
	query := `
		SELECT id, user_id, provider, enc_key_blob, base_url, label, purpose_default, status, last_used_at, created_at, updated_at
		FROM providers WHERE id = $1
	`

	err := database.Pool.QueryRow(ctx, query, id).Scan(
		&p.ID, &p.UserID, &p.Provider, &p.EncKeyBlob, &p.BaseURL, &p.Label, &p.PurposeDefault,
		&p.Status, &p.LastUsedAt, &p.CreatedAt, &p.UpdatedAt,
	)

	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrProviderNotFound
		}
		return nil, err
	}

	return p, nil
}

// ListProvidersByUser 获取用户的供应商列表
func ListProvidersByUser(ctx context.Context, userID uuid.UUID) ([]models.Provider, error) {
	query := `
		SELECT id, user_id, provider, enc_key_blob, base_url, label, purpose_default, status, last_used_at, created_at, updated_at
		FROM providers
		WHERE user_id = $1 AND status != 'deleted'
		ORDER BY created_at DESC
	`

	rows, err := database.Pool.Query(ctx, query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var providers []models.Provider
	for rows.Next() {
		var p models.Provider
		err := rows.Scan(
			&p.ID, &p.UserID, &p.Provider, &p.EncKeyBlob, &p.BaseURL, &p.Label, &p.PurposeDefault,
			&p.Status, &p.LastUsedAt, &p.CreatedAt, &p.UpdatedAt,
		)
		if err != nil {
			return nil, err
		}
		// 不暴露 enc_key_blob
		p.EncKeyBlob = ""
		providers = append(providers, p)
	}

	return providers, nil
}

// UpdateProvider 更新供应商配置
func UpdateProvider(ctx context.Context, id uuid.UUID, updates map[string]interface{}) error {
	return nil // TODO: 实现动态更新
}

// DeleteProvider 删除供应商配置（软删除）
func DeleteProvider(ctx context.Context, id uuid.UUID) error {
	query := `UPDATE providers SET status = 'deleted', updated_at = NOW() WHERE id = $1`
	_, err := database.Pool.Exec(ctx, query, id)
	return err
}

// UpdateLastUsed 更新最后使用时间
func UpdateLastUsed(ctx context.Context, id uuid.UUID) error {
	query := `UPDATE providers SET last_used_at = NOW() WHERE id = $1`
	_, err := database.Pool.Exec(ctx, query, id)
	return err
}
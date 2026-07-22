package users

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
	ErrUserNotFound      = errors.New("user not found")
	ErrUserAlreadyExists = errors.New("user already exists")
)

// CreateUser create a new user
func CreateUser(ctx context.Context, phone, nickname string) (*models.User, error) {
	user := &models.User{
		ID:        uuid.New(),
		Phone:     phone,
		Nickname:  nickname,
		Status:    "active",
		CreatedAt: time.Now(),
		UpdatedAt: time.Now(),
	}

	query := `
		INSERT INTO users (id, phone, nickname, status, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id, phone, nickname, status, created_at, updated_at
	`

	err := database.Pool.QueryRow(ctx, query,
		user.ID, user.Phone, user.Nickname, user.Status, user.CreatedAt, user.UpdatedAt,
	).Scan(&user.ID, &user.Phone, &user.Nickname, &user.Status, &user.CreatedAt, &user.UpdatedAt)
	
	if err != nil {
		return nil, err
	}

	return user, nil
}

// GetUserByID get user by ID
func GetUserByID(ctx context.Context, id uuid.UUID) (*models.User, error) {
	user := &models.User{}
	query := `
		SELECT id, phone, email, nickname, avatar, bio, status, created_at, updated_at
		FROM users WHERE id = $1
	`

	err := database.Pool.QueryRow(ctx, query, id).Scan(
		&user.ID, &user.Phone, &user.Email, &user.Nickname,
		&user.Avatar, &user.Bio, &user.Status,
		&user.CreatedAt, &user.UpdatedAt,
	)

	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrUserNotFound
		}
		return nil, err
	}

	return user, nil
}

// GetUserByPhone get user by phone
func GetUserByPhone(ctx context.Context, phone string) (*models.User, error) {
	user := &models.User{}
	query := `
		SELECT id, phone, email, nickname, avatar, bio, status, created_at, updated_at
		FROM users WHERE phone = $1
	`

	err := database.Pool.QueryRow(ctx, query, phone).Scan(
		&user.ID, &user.Phone, &user.Email, &user.Nickname,
		&user.Avatar, &user.Bio, &user.Status,
		&user.CreatedAt, &user.UpdatedAt,
	)

	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrUserNotFound
		}
		return nil, err
	}

	return user, nil
}

// UpdateUser update user
func UpdateUser(ctx context.Context, id uuid.UUID, updates map[string]interface{}) error {
	// Build dynamic update query
	// TODO: implement proper update logic
	return nil
}

// CreateVerificationCode create verification code
func CreateVerificationCode(ctx context.Context, phone, code, purpose string, expiry time.Duration) error {
	query := `
		INSERT INTO verification_codes (id, phone, code, purpose, expires_at, used, created_at)
		VALUES (gen_random_uuid(), $1, $2, $3, $4, false, NOW())
	`

	_, err := database.Pool.Exec(ctx, query, phone, code, purpose, time.Now().Add(expiry))
	return err
}

// VerifyCode verify code
func VerifyCode(ctx context.Context, phone, code, purpose string) (bool, error) {
	query := `
		UPDATE verification_codes
		SET used = true
		WHERE phone = $1 AND code = $2 AND purpose = $3
		  AND expires_at > NOW() AND used = false
	`

	result, err := database.Pool.Exec(ctx, query, phone, code, purpose)
	if err != nil {
		return false, err
	}

	return result.RowsAffected() > 0, nil
}
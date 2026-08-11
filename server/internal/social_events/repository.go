package social_events

import (
	"context"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"

	"aimessage/pkg/models"
)

type Repository struct {
	db *pgxpool.Pool
}

func NewRepository(db *pgxpool.Pool) *Repository {
	return &Repository{db: db}
}

// GetByUser 获取用户的所有事件
func (r *Repository) GetByUser(ctx context.Context, userID uuid.UUID, from, to time.Time) ([]models.SocialEvent, error) {
	var events []models.SocialEvent
	query := `
		SELECT * FROM social_events 
		WHERE user_id = $1 
		  AND event_date >= $2 
		  AND event_date <= $3
		ORDER BY event_date ASC
	`
	rows, err := r.db.Query(ctx, query, userID, from, to)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	
	for rows.Next() {
		var event models.SocialEvent
		if err := rows.Scan(
			&event.ID, &event.UserID, &event.Type, &event.Title, &event.Description,
			&event.EventDate, &event.PeerID, &event.PeerName, &event.ConversationID,
			&event.RemindDaysBefore, &event.IsReminded, &event.Source, &event.SourceDate,
			&event.IsRecurring, &event.IsAIExtracted, &event.CreatedAt, &event.UpdatedAt,
		); err != nil {
			return nil, err
		}
		events = append(events, event)
	}
	return events, nil
}

// GetUpcoming 获取即将到来的事件（未来30天）
func (r *Repository) GetUpcoming(ctx context.Context, userID uuid.UUID) ([]models.SocialEvent, error) {
	var events []models.SocialEvent
	query := `
		SELECT * FROM social_events 
		WHERE user_id = $1 
		  AND event_date >= CURRENT_DATE
		  AND event_date <= CURRENT_DATE + INTERVAL '30 days'
		ORDER BY event_date ASC
	`
	rows, err := r.db.Query(ctx, query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	
	for rows.Next() {
		var event models.SocialEvent
		if err := rows.Scan(
			&event.ID, &event.UserID, &event.Type, &event.Title, &event.Description,
			&event.EventDate, &event.PeerID, &event.PeerName, &event.ConversationID,
			&event.RemindDaysBefore, &event.IsReminded, &event.Source, &event.SourceDate,
			&event.IsRecurring, &event.IsAIExtracted, &event.CreatedAt, &event.UpdatedAt,
		); err != nil {
			return nil, err
		}
		events = append(events, event)
	}
	return events, nil
}

// Create 创建事件
func (r *Repository) Create(ctx context.Context, event *models.SocialEvent) error {
	query := `
		INSERT INTO social_events (
			user_id, type, title, description, event_date,
			peer_id, peer_name, conversation_id,
			remind_days_before, source, source_date, is_recurring, is_ai_extracted
		) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
		RETURNING id, created_at, updated_at
	`
	return r.db.QueryRow(ctx, query,
		event.UserID,
		event.Type,
		event.Title,
		event.Description,
		event.EventDate,
		event.PeerID,
		event.PeerName,
		event.ConversationID,
		event.RemindDaysBefore,
		event.Source,
		event.SourceDate,
		event.IsRecurring,
		event.IsAIExtracted,
	).Scan(&event.ID, &event.CreatedAt, &event.UpdatedAt)
}

// Update 更新事件
func (r *Repository) Update(ctx context.Context, event *models.SocialEvent) error {
	query := `
		UPDATE social_events SET
			title = $1,
			description = $2,
			event_date = $3,
			remind_days_before = $4,
			updated_at = NOW()
		WHERE id = $5 AND user_id = $6
	`
	_, err := r.db.Exec(ctx, query,
		event.Title,
		event.Description,
		event.EventDate,
		event.RemindDaysBefore,
		event.ID,
		event.UserID,
	)
	return err
}

// Delete 删除事件
func (r *Repository) Delete(ctx context.Context, userID, eventID uuid.UUID) error {
	query := `DELETE FROM social_events WHERE id = $1 AND user_id = $2`
	_, err := r.db.Exec(ctx, query, eventID, userID)
	return err
}
package models

import (
	"time"

	"github.com/google/uuid"
)

// SocialEvent 社交事件
type SocialEvent struct {
	ID          uuid.UUID  `json:"id" db:"id"`
	UserID      uuid.UUID  `json:"user_id" db:"user_id"`

	// 事件基本信息
	Type        string     `json:"type" db:"type"`           // birthday/milestone/activity/reminder
	Title       string     `json:"title" db:"title"`
	Description *string    `json:"description,omitempty" db:"description"`
	EventDate   time.Time  `json:"event_date" db:"event_date"`

	// 关联信息
	PeerID         *uuid.UUID `json:"peer_id,omitempty" db:"peer_id"`
	PeerName       *string    `json:"peer_name,omitempty" db:"peer_name"`
	ConversationID *uuid.UUID `json:"conversation_id,omitempty" db:"conversation_id"`

	// 提醒设置
	RemindDaysBefore int    `json:"remind_days_before" db:"remind_days_before"`
	IsReminded       bool   `json:"is_reminded" db:"is_reminded"`

	// 来源
	Source       string     `json:"source" db:"source"`
	SourceDate   *time.Time `json:"source_date,omitempty" db:"source_date"`
	IsRecurring  bool       `json:"is_recurring" db:"is_recurring"`

	// AI提取标记
	IsAIExtracted bool `json:"is_ai_extracted" db:"is_ai_extracted"`

	CreatedAt time.Time `json:"created_at" db:"created_at"`
	UpdatedAt time.Time `json:"updated_at" db:"updated_at"`
}
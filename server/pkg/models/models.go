package models

import (
	"time"

	"github.com/google/uuid"
)

// User 用户模型
type User struct {
	ID        uuid.UUID  `json:"id" db:"id"`
	Phone     string     `json:"phone" db:"phone"`
	Email     *string    `json:"email,omitempty" db:"email"`
	Nickname  string     `json:"nickname" db:"nickname"`
	Avatar    *string    `json:"avatar,omitempty" db:"avatar"`
	Gender    *string    `json:"gender,omitempty" db:"gender"`
	Birthday  *string    `json:"birthday,omitempty" db:"birthday"`
	Bio       *string    `json:"bio,omitempty" db:"bio"`
	Interests *string    `json:"interests,omitempty" db:"interests"`
	Status    string     `json:"status" db:"status"`
	CreatedAt time.Time  `json:"created_at" db:"created_at"`
	UpdatedAt time.Time  `json:"updated_at" db:"updated_at"`
}

// Agent 分身模型
type Agent struct {
	ID              uuid.UUID  `json:"id" db:"id"`
	UserID          uuid.UUID  `json:"user_id" db:"user_id"`
	Name            string     `json:"name" db:"name"`
	Avatar          *string    `json:"avatar,omitempty" db:"avatar"`
	PersonaPrompt   string     `json:"persona_prompt" db:"persona_prompt"`
	Style           *JSONB     `json:"style,omitempty" db:"style"`
	DefaultProvider *uuid.UUID `json:"default_provider_id,omitempty" db:"default_provider_id"`
	DefaultAutonomy string     `json:"default_autonomy" db:"default_autonomy"`
	Status          string     `json:"status" db:"status"`
	CreatedAt       time.Time  `json:"created_at" db:"created_at"`
	UpdatedAt       time.Time  `json:"updated_at" db:"updated_at"`
}

// Provider 供应商模型
type Provider struct {
	ID             uuid.UUID  `json:"id" db:"id"`
	UserID         uuid.UUID  `json:"user_id" db:"user_id"`
	Provider       string     `json:"provider" db:"provider"`
	EncKeyBlob     string     `json:"-" db:"enc_key_blob"` // 不暴露给前端
	BaseURL        *string    `json:"base_url,omitempty" db:"base_url"`
	Label          *string    `json:"label,omitempty" db:"label"`
	PurposeDefault *string    `json:"purpose_default,omitempty" db:"purpose_default"`
	Status         string     `json:"status" db:"status"`
	LastUsedAt     *time.Time `json:"last_used_at,omitempty" db:"last_used_at"`
	CreatedAt      time.Time  `json:"created_at" db:"created_at"`
	UpdatedAt      time.Time  `json:"updated_at" db:"updated_at"`
}

// UserAIConfig 用户AI配置模型
type UserAIConfig struct {
	ID           uuid.UUID `json:"id" db:"id"`
	UserID       uuid.UUID `json:"user_id" db:"user_id"`
	ProviderID   string    `json:"provider_id" db:"provider_id"`
	BaseURL      string    `json:"base_url" db:"base_url"`
	ChatModel    string    `json:"chat_model" db:"chat_model"`
	VisionModel  string    `json:"vision_model" db:"vision_model"`
	SummaryModel string    `json:"summary_model" db:"summary_model"`
	CreatedAt    time.Time `json:"created_at" db:"created_at"`
	UpdatedAt    time.Time `json:"updated_at" db:"updated_at"`
}

// Conversation 会话模型
type Conversation struct {
	ID          uuid.UUID  `json:"id" db:"id"`
	Type        string     `json:"type" db:"type"`
	Mode        string     `json:"mode" db:"mode"`
	HostAgentID *uuid.UUID `json:"host_agent_id,omitempty" db:"host_agent_id"`
	State       *JSONB     `json:"state,omitempty" db:"state"`
	Name        string     `json:"name,omitempty" db:"name"`           // 群名称
	Avatar      string     `json:"avatar,omitempty" db:"avatar"`       // 群头像
	OwnerID     *uuid.UUID `json:"owner_id,omitempty" db:"owner_id"`   // 群主ID
	CreatedAt   time.Time  `json:"created_at" db:"created_at"`
	UpdatedAt   time.Time  `json:"updated_at" db:"updated_at"`
}

// ConversationParticipant 会话参与者模型
type ConversationParticipant struct {
	ConversationID uuid.UUID  `json:"conversation_id" db:"conversation_id"`
	UserID         uuid.UUID  `json:"user_id" db:"user_id"`
	Role           string     `json:"role" db:"role"`
	JoinedAt       time.Time  `json:"joined_at" db:"joined_at"`
	Nickname       string     `json:"nickname" db:"nickname"` // 用户昵称（JOIN 查询）
	Avatar         *string    `json:"avatar" db:"avatar"`     // 用户头像（JOIN 查询）
}

// Message 消息模型
type Message struct {
	ID             uuid.UUID  `json:"id" db:"id"`
	ConversationID uuid.UUID  `json:"conversation_id" db:"conversation_id"`
	Seq            int64      `json:"seq" db:"seq"`
	SenderType     string     `json:"sender_type" db:"sender_type"`
	SenderUID      *uuid.UUID `json:"sender_uid,omitempty" db:"sender_uid"`
	AgentID        *uuid.UUID `json:"agent_id,omitempty" db:"agent_id"`
	Body           JSONB      `json:"body" db:"body"`
	AiMeta         *JSONB     `json:"ai_meta,omitempty" db:"ai_meta"`
	CreatedAt      time.Time  `json:"created_at" db:"created_at"`
}

// Memory 记忆模型
type Memory struct {
	ID          uuid.UUID  `json:"id" db:"id"`
	UserID      uuid.UUID  `json:"user_id" db:"user_id"`
	AgentID     *uuid.UUID `json:"agent_id,omitempty" db:"agent_id"`
	Kind        string     `json:"kind" db:"kind"`
	Content     string     `json:"content" db:"content"`
	SourceMsgID *uuid.UUID `json:"source_msg_id,omitempty" db:"source_msg_id"`
	Metadata    *JSONB     `json:"metadata,omitempty" db:"metadata"`
	ExpiresAt   *time.Time `json:"expires_at,omitempty" db:"expires_at"`
	CreatedAt   time.Time  `json:"created_at" db:"created_at"`
}

// JSONB type for JSON data
type JSONB map[string]interface{}

// VerificationCode 验证码模型
type VerificationCode struct {
	ID        uuid.UUID `json:"id" db:"id"`
	Phone     string    `json:"phone" db:"phone"`
	Code      string    `json:"-" db:"code"` // 不暴露给前端
	Purpose   string    `json:"purpose" db:"purpose"`
	ExpiresAt time.Time `json:"expires_at" db:"expires_at"`
	Used      bool      `json:"used" db:"used"`
	CreatedAt time.Time `json:"created_at" db:"created_at"`
}

// Session 会话模型
type Session struct {
	ID               uuid.UUID `json:"id" db:"id"`
	UserID           uuid.UUID `json:"user_id" db:"user_id"`
	RefreshTokenHash string    `json:"-" db:"refresh_token_hash"`
	DeviceInfo       *JSONB    `json:"device_info,omitempty" db:"device_info"`
	IPAddress        *string   `json:"ip_address,omitempty" db:"ip_address"`
	ExpiresAt        time.Time `json:"expires_at" db:"expires_at"`
	CreatedAt        time.Time `json:"created_at" db:"created_at"`
}

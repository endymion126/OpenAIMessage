package handlers

import (
	"context"
	"encoding/json"
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/conversations"
	"aimessage/internal/messages"
	"aimessage/internal/websocket"
	"aimessage/pkg/models"
)

type MessageHandler struct {
	hub *websocket.Hub
}

func NewMessageHandler(hub *websocket.Hub) *MessageHandler {
	return &MessageHandler{hub: hub}
}

type SendMessageRequest struct {
	SenderType string          `json:"sender_type" binding:"required,oneof=human agent"`
	Body       models.JSONB    `json:"body" binding:"required"`
	AgentID    *string         `json:"agent_id"`
	AiMeta     *models.JSONB   `json:"ai_meta"`
}

// List 获取会话消息列表
func (h *MessageHandler) List(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	convID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	uid, _ := uuid.Parse(userID)
	isParticipant, err := conversations.IsParticipant(c.Request.Context(), convID, uid)
	if err != nil || !isParticipant {
		c.JSON(http.StatusForbidden, gin.H{"error": "not a participant"})
		return
	}

	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "50"))
	offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))

	// 使用包含已读状态的查询
	msgs, err := messages.GetMessagesWithReadStatus(c.Request.Context(), convID, limit, offset)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// 更新已读序号
	if len(msgs) > 0 {
		// 获取第一条消息的 seq（已按 seq DESC 排序）
		if firstMsg, ok := msgs[0]["seq"].(int64); ok {
			_ = messages.UpdateLastReadSeq(c.Request.Context(), convID, uid, firstMsg)
		}
	}

	// 反转顺序（最旧的在前）
	result := make([]map[string]interface{}, len(msgs))
	for i, msg := range msgs {
		result[len(msgs)-1-i] = msg
	}

	c.JSON(http.StatusOK, gin.H{"data": result})
}

// Send 发送消息
func (h *MessageHandler) Send(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	convID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	var req SendMessageRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	isParticipant, err := conversations.IsParticipant(c.Request.Context(), convID, uid)
	if err != nil || !isParticipant {
		c.JSON(http.StatusForbidden, gin.H{"error": "not a participant"})
		return
	}

	// 获取下一个序号
	seq, err := messages.GetNextSeq(c.Request.Context(), convID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to get sequence"})
		return
	}

	var senderUID *uuid.UUID
	var agentID *uuid.UUID

	if req.SenderType == "human" {
		senderUID = &uid
	} else if req.AgentID != nil {
		id, _ := uuid.Parse(*req.AgentID)
		agentID = &id
	}

	msg, err := messages.CreateMessage(
		c.Request.Context(),
		convID,
		seq,
		req.SenderType,
		senderUID,
		agentID,
		req.Body,
		req.AiMeta,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// WebSocket 广播消息给其他参与者
	if h.hub != nil {
		go h.broadcastMessage(c.Request.Context(), convID, userID, msg, req.Body)
	}

	c.JSON(http.StatusOK, gin.H{
		"message_id": msg.ID.String(),
		"seq":        msg.Seq,
		"timestamp":  msg.CreatedAt.UnixMilli(),
	})
}

// broadcastMessage 广播消息给会话的其他参与者
func (h *MessageHandler) broadcastMessage(ctx context.Context, convID uuid.UUID, senderID string, msg *models.Message, body models.JSONB) {
	participants, err := conversations.GetConversationParticipants(ctx, convID)
	if err != nil {
		return
	}

	// 查询发送者昵称
	senderName := "用户"
	if h.hub != nil && msg.SenderUID != nil {
		db := h.hub.GetDB()
		if db != nil {
			var nickname string
			err := db.QueryRow(ctx, 
				"SELECT nickname FROM users WHERE id = $1", 
				msg.SenderUID.String(),
			).Scan(&nickname)
			if err == nil && nickname != "" {
				senderName = nickname
			}
		}
	}

	payload, err := json.Marshal(map[string]interface{}{
		"type":            "message",
		"id":              msg.ID.String(),
		"conversation_id": convID.String(),
		"seq":             msg.Seq,
		"sender_type":     msg.SenderType,
		"sender_uid":      msg.SenderUID,
		"sender_name":     senderName,
		"agent_id":        msg.AgentID,
		"body":            body,
		"created_at":      msg.CreatedAt.UnixMilli(),
	})
	if err != nil {
		return
	}

	for _, participantID := range participants {
		// 广播给所有参与者包括发送者（用于多端同步）
		h.hub.SendToUser(participantID.String(), payload)
	}
}
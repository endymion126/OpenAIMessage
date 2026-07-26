package handlers

import (
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/moments"
	"aimessage/pkg/models"
)

type MomentHandler struct{}

func NewMomentHandler() *MomentHandler {
	return &MomentHandler{}
}

type CreateMomentRequest struct {
	Origin     string        `json:"origin" binding:"oneof=human ai_assisted ai_auto"`
	Content    interface{}   `json:"content" binding:"required"`
	MediaIDs   []string      `json:"media_ids"`
	Visibility string        `json:"visibility" binding:"oneof=friends close_friends public"`
}

type CreateInteractionRequest struct {
	Kind       string  `json:"kind" binding:"required,oneof=like comment"`
	Content    string  `json:"content"`
	ActorType  string  `json:"actor_type" binding:"oneof=human agent"`
	AgentID    *string `json:"agent_id"`
}

// List 获取轻友圈动态列表
func (h *MomentHandler) List(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	uid, _ := uuid.Parse(userID)
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "20"))
	offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))

	momentList, err := moments.ListMoments(c.Request.Context(), uid, limit, offset)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"data": momentList})
}

// Create 创建动态
func (h *MomentHandler) Create(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req CreateMomentRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	
	origin := req.Origin
	if origin == "" {
		origin = "human"
	}
	
	visibility := req.Visibility
	if visibility == "" {
		visibility = "friends"
	}

	content, ok := req.Content.(map[string]interface{})
	if !ok {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid content format"})
		return
	}

	m, err := moments.CreateMoment(
		c.Request.Context(),
		uid,
		origin,
		models.JSONB(content),
		req.MediaIDs,
		visibility,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":         m.ID.String(),
		"user_id":    m.UserID.String(),
		"origin":     m.Origin,
		"content":    m.Content,
		"media_ids":  m.MediaIDs,
		"visibility": m.Visibility,
		"created_at": m.CreatedAt,
	})
}

// CreateInteraction 创建互动
func (h *MomentHandler) CreateInteraction(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	momentID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid moment id"})
		return
	}

	var req CreateInteractionRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	actorType := req.ActorType
	if actorType == "" {
		actorType = "human"
	}

	var agentID *uuid.UUID
	if req.AgentID != nil {
		id, _ := uuid.Parse(*req.AgentID)
		agentID = &id
	}

	i, err := moments.CreateInteraction(
		c.Request.Context(),
		momentID,
		uid,
		actorType,
		req.Kind,
		req.Content,
		agentID,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":         i.ID.String(),
		"moment_id":  i.MomentID.String(),
		"actor_uid":  i.ActorUID.String(),
		"actor_type": i.ActorType,
		"agent_id":   i.AgentID,
		"kind":       i.Kind,
		"content":    i.Content,
		"created_at": i.CreatedAt,
	})
}

// DeleteInteraction 删除互动（取消点赞/删除评论）
func (h *MomentHandler) DeleteInteraction(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	momentID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid moment id"})
		return
	}

	interactionID, err := uuid.Parse(c.Param("iid"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid interaction id"})
		return
	}

	uid, _ := uuid.Parse(userID)

	// TODO: 验证是否是自己的互动
	err = moments.DeleteInteraction(c.Request.Context(), momentID, interactionID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"success": true})
}

// ListDrafts 获取草稿列表
func (h *MomentHandler) ListDrafts(c *gin.Context) {
	// TODO: 实现真正的草稿列表
	c.JSON(http.StatusOK, gin.H{
		"data": []map[string]interface{}{
			{
				"id":         uuid.New().String(),
				"suggestion": "可以分享今天的照片",
			},
		},
	})
}
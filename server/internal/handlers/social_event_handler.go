package handlers

import (
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/social_events"
	"aimessage/pkg/models"
)

type SocialEventHandler struct {
	repo *social_events.Repository
}

func NewSocialEventHandler(repo *social_events.Repository) *SocialEventHandler {
	return &SocialEventHandler{repo: repo}
}

// List 获取事件列表
// GET /v1/social-events
func (h *SocialEventHandler) List(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}

	// 解析日期参数
	fromStr := c.DefaultQuery("from", time.Now().Format("2006-01-02"))
	toStr := c.DefaultQuery("to", time.Now().AddDate(0, 1, 0).Format("2006-01-02"))

	from, err := time.Parse("2006-01-02", fromStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid from date"})
		return
	}
	to, err := time.Parse("2006-01-02", toStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid to date"})
		return
	}

	events, err := h.repo.GetByUser(c.Request.Context(), userID, from, to)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"data": events})
}

// Create 创建事件
// POST /v1/social-events
func (h *SocialEventHandler) Create(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}

	var req struct {
		Type             string  `json:"type" binding:"required"`
		Title            string  `json:"title" binding:"required"`
		Description      *string `json:"description"`
		EventDate        string  `json:"event_date" binding:"required"`
		PeerID           *string `json:"peer_id"`
		PeerName         *string `json:"peer_name"`
		ConversationID   *string `json:"conversation_id"`
		RemindDaysBefore int     `json:"remind_days_before"`
		Source           string  `json:"source"`
		IsRecurring      bool    `json:"is_recurring"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	eventDate, err := time.Parse("2006-01-02", req.EventDate)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event_date"})
		return
	}

	event := &models.SocialEvent{
		UserID:           userID,
		Type:             req.Type,
		Title:            req.Title,
		Description:      req.Description,
		EventDate:        eventDate,
		PeerName:         req.PeerName,
		RemindDaysBefore: req.RemindDaysBefore,
		Source:           req.Source,
		IsRecurring:      req.IsRecurring,
	}

	if req.RemindDaysBefore == 0 {
		event.RemindDaysBefore = 3
	}
	if req.Source == "" {
		event.Source = "手动添加"
	}

	if req.PeerID != nil {
		id, err := uuid.Parse(*req.PeerID)
		if err == nil {
			event.PeerID = &id
		}
	}
	if req.ConversationID != nil {
		id, err := uuid.Parse(*req.ConversationID)
		if err == nil {
			event.ConversationID = &id
		}
	}

	if err := h.repo.Create(c.Request.Context(), event); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"data": event})
}

// Update 更新事件
// PUT /v1/social-events/:id
func (h *SocialEventHandler) Update(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	eventID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event id"})
		return
	}

	var req struct {
		Title            string  `json:"title" binding:"required"`
		Description      *string `json:"description"`
		EventDate        string  `json:"event_date" binding:"required"`
		RemindDaysBefore int     `json:"remind_days_before"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	eventDate, err := time.Parse("2006-01-02", req.EventDate)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event_date"})
		return
	}

	event := &models.SocialEvent{
		ID:               eventID,
		UserID:           userID,
		Title:            req.Title,
		Description:      req.Description,
		EventDate:        eventDate,
		RemindDaysBefore: req.RemindDaysBefore,
	}

	if err := h.repo.Update(c.Request.Context(), event); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"data": event})
}

// Delete 删除事件
// DELETE /v1/social-events/:id
func (h *SocialEventHandler) Delete(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	eventID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event id"})
		return
	}

	if err := h.repo.Delete(c.Request.Context(), userID, eventID); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "deleted"})
}
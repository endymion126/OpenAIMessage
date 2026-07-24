package handlers

import (
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"aimessage/internal/ai_configs"
	"aimessage/internal/auth"
	"aimessage/pkg/models"
)

// AIConfigHandler AI配置Handler
type AIConfigHandler struct {
	repo *ai_configs.Repository
}

// NewAIConfigHandler 创建Handler
func NewAIConfigHandler(repo *ai_configs.Repository) *AIConfigHandler {
	return &AIConfigHandler{repo: repo}
}

// Create 创建AI配置
// POST /v1/users/me/ai-configs
func (h *AIConfigHandler) Create(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	if userIDStr == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	
	var req struct {
		ProviderID   string `json:"provider_id" binding:"required"`
		BaseURL      string `json:"base_url" binding:"required"`
		ChatModel    string `json:"chat_model"`
		VisionModel  string `json:"vision_model"`
		SummaryModel string `json:"summary_model"`
	}
	
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	
	config := &models.UserAIConfig{
		UserID:       userID,
		ProviderID:   req.ProviderID,
		BaseURL:      req.BaseURL,
		ChatModel:    req.ChatModel,
		VisionModel:  req.VisionModel,
		SummaryModel: req.SummaryModel,
	}
	
	if err := h.repo.Upsert(c.Request.Context(), config); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	c.JSON(http.StatusCreated, gin.H{"data": config})
}

// List 获取用户所有AI配置
// GET /v1/users/me/ai-configs
func (h *AIConfigHandler) List(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	if userIDStr == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	
	configs, err := h.repo.GetByUserID(c.Request.Context(), userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	c.JSON(http.StatusOK, gin.H{"data": configs})
}

// Get 获取指定供应商的配置
// GET /v1/users/me/ai-configs/:provider_id
func (h *AIConfigHandler) Get(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	if userIDStr == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	
	providerID := c.Param("provider_id")
	
	config, err := h.repo.GetByUserIDAndProvider(c.Request.Context(), userID, providerID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	if config == nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "config not found"})
		return
	}
	
	c.JSON(http.StatusOK, gin.H{"data": config})
}

// Update 更新AI配置
// PATCH /v1/users/me/ai-configs/:provider_id
func (h *AIConfigHandler) Update(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	if userIDStr == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	
	providerID := c.Param("provider_id")
	
	// 获取现有配置
	config, err := h.repo.GetByUserIDAndProvider(c.Request.Context(), userID, providerID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	if config == nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "config not found"})
		return
	}
	
	// 解析请求
	var req struct {
		BaseURL      string `json:"base_url"`
		ChatModel    string `json:"chat_model"`
		VisionModel  string `json:"vision_model"`
		SummaryModel string `json:"summary_model"`
	}
	
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	
	// 更新
	updated, err := h.repo.Update(
		c.Request.Context(),
		config.ID,
		req.BaseURL,
		req.ChatModel,
		req.VisionModel,
		req.SummaryModel,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	c.JSON(http.StatusOK, gin.H{"data": updated})
}

// Delete 删除AI配置
// DELETE /v1/users/me/ai-configs/:provider_id
func (h *AIConfigHandler) Delete(c *gin.Context) {
	userIDStr := auth.GetUserID(c)
	if userIDStr == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	
	userID, err := uuid.Parse(userIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	
	providerID := c.Param("provider_id")
	
	// 获取现有配置
	config, err := h.repo.GetByUserIDAndProvider(c.Request.Context(), userID, providerID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	if config == nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "config not found"})
		return
	}
	
	// 删除
	if err := h.repo.Delete(c.Request.Context(), config.ID); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	
	c.JSON(http.StatusOK, gin.H{"message": "deleted"})
}
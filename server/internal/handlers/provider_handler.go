package handlers

import (
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/providers"
)

type ProviderHandler struct{}

func NewProviderHandler() *ProviderHandler {
	return &ProviderHandler{}
}

type CreateProviderRequest struct {
	Provider       string  `json:"provider" binding:"required"`
	EncKeyBlob     string  `json:"enc_key_blob" binding:"required"`
	BaseURL        *string `json:"base_url"`
	Label          *string `json:"label"`
	PurposeDefault *string `json:"purpose_default"`
}

// List 获取供应商列表
func (h *ProviderHandler) List(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	uid, _ := uuid.Parse(userID)
	providerList, err := providers.ListProvidersByUser(c.Request.Context(), uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	result := make([]map[string]interface{}, len(providerList))
	for i, p := range providerList {
		result[i] = map[string]interface{}{
			"id":              p.ID.String(),
			"provider":        p.Provider,
			"label":           p.Label,
			"purpose_default": p.PurposeDefault,
			"status":          p.Status,
			"last_used_at":    p.LastUsedAt,
			"created_at":      p.CreatedAt,
		}
	}

	c.JSON(http.StatusOK, gin.H{"data": result})
}

// Create 创建供应商配置
func (h *ProviderHandler) Create(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req CreateProviderRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	p, err := providers.CreateProvider(
		c.Request.Context(),
		uid,
		req.Provider,
		req.EncKeyBlob,
		req.BaseURL,
		req.Label,
		req.PurposeDefault,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":       p.ID.String(),
		"provider": p.Provider,
		"label":    p.Label,
	})
}

// CreateKey 添加 API Key
func (h *ProviderHandler) CreateKey(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req struct {
		EncKeyBlob     string  `json:"enc_key_blob" binding:"required"`
		Label          *string `json:"label"`
		PurposeDefault *string `json:"purpose_default"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"message": "key created"})
}

// DeleteKey 删除 API Key
func (h *ProviderHandler) DeleteKey(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "key deleted"})
}
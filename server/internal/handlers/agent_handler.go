package handlers

import (
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/agents"
	"aimessage/pkg/models"
)

type AgentHandler struct{}

func NewAgentHandler() *AgentHandler {
	return &AgentHandler{}
}

type CreateAgentRequest struct {
	Name          string      `json:"name" binding:"required"`
	PersonaPrompt string      `json:"persona_prompt" binding:"required"`
	Style         interface{} `json:"style"`
}

type UpdateAgentRequest struct {
	Name              string      `json:"name,omitempty"`
	PersonaPrompt     string      `json:"persona_prompt,omitempty"`
	Style             interface{} `json:"style,omitempty"`
	Avatar            string      `json:"avatar,omitempty"`
	DefaultProviderID *string     `json:"default_provider_id,omitempty"`
	Status            string      `json:"status,omitempty"`
}

type UpdateHostingRulesRequest struct {
	Autonomy string      `json:"autonomy" binding:"oneof=L1 L2 L3"`
	Schedule interface{} `json:"schedule"`
}

// List 获取分身列表
func (h *AgentHandler) List(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	uid, _ := uuid.Parse(userID)
	agentList, err := agents.ListAgentsByUser(c.Request.Context(), uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	result := make([]map[string]interface{}, len(agentList))
	for i, agent := range agentList {
		result[i] = map[string]interface{}{
			"id":               agent.ID.String(),
			"name":             agent.Name,
			"avatar":           agent.Avatar,
			"default_autonomy": agent.DefaultAutonomy,
			"status":           agent.Status,
			"style":            agent.Style,
			"default_provider_id": func() string {
				if agent.DefaultProvider != nil {
					return agent.DefaultProvider.String()
				}
				return ""
			}(),
			"created_at":       agent.CreatedAt,
		}
	}

	c.JSON(http.StatusOK, gin.H{"data": result})
}

// Create 创建分身
func (h *AgentHandler) Create(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req CreateAgentRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	var style *models.JSONB
	if req.Style != nil {
		if s, ok := req.Style.(map[string]interface{}); ok {
			styleVar := models.JSONB(s)
			style = &styleVar
		}
	}

	agent, err := agents.CreateAgent(c.Request.Context(), uid, req.Name, req.PersonaPrompt, style)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":      agent.ID.String(),
		"name":    agent.Name,
		"status":  agent.Status,
	})
}

// Get 获取分身详情
func (h *AgentHandler) Get(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	agentID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid agent id"})
		return
	}

	agent, err := agents.GetAgentByID(c.Request.Context(), agentID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "agent not found"})
		return
	}

	// 验证所有权
	uid, _ := uuid.Parse(userID)
	if agent.UserID != uid {
		c.JSON(http.StatusForbidden, gin.H{"error": "not authorized"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"id":               agent.ID.String(),
		"name":             agent.Name,
		"avatar":           agent.Avatar,
		"persona_prompt":   agent.PersonaPrompt,
		"style":            agent.Style,
		"default_provider_id": func() string {
			if agent.DefaultProvider != nil {
				return agent.DefaultProvider.String()
			}
			return ""
		}(),
		"default_autonomy": agent.DefaultAutonomy,
		"status":           agent.Status,
		"created_at":       agent.CreatedAt,
		"updated_at":       agent.UpdatedAt,
	})
}

// Update 更新分身
func (h *AgentHandler) Update(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	agentID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid agent id"})
		return
	}

	var req UpdateAgentRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	agent, err := agents.GetAgentByID(c.Request.Context(), agentID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "agent not found"})
		return
	}

	uid, _ := uuid.Parse(userID)
	if agent.UserID != uid {
		c.JSON(http.StatusForbidden, gin.H{"error": "not authorized"})
		return
	}

	updates := make(map[string]interface{})
	if req.Name != "" {
		updates["name"] = req.Name
	}
	if req.PersonaPrompt != "" {
		updates["persona_prompt"] = req.PersonaPrompt
	}
	if req.Avatar != "" {
		updates["avatar"] = req.Avatar
	}
	if req.Style != nil {
		updates["style"] = req.Style
	}
	if req.DefaultProviderID != nil {
		providerID, err := uuid.Parse(*req.DefaultProviderID)
		if err == nil {
			updates["default_provider_id"] = providerID
		}
	}
	if req.Status != "" {
		updates["status"] = req.Status
	}

	if len(updates) > 0 {
		err = agents.UpdateAgent(c.Request.Context(), agentID, updates)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			return
		}
	}

	c.JSON(http.StatusOK, gin.H{"message": "agent updated"})
}

// Delete 删除分身
func (h *AgentHandler) Delete(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	agentID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid agent id"})
		return
	}

	agent, err := agents.GetAgentByID(c.Request.Context(), agentID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "agent not found"})
		return
	}

	uid, _ := uuid.Parse(userID)
	if agent.UserID != uid {
		c.JSON(http.StatusForbidden, gin.H{"error": "not authorized"})
		return
	}

	err = agents.DeleteAgent(c.Request.Context(), agentID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "agent deleted"})
}

// UpdateHostingRules 更新托管规则
func (h *AgentHandler) UpdateHostingRules(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	agentID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid agent id"})
		return
	}

	var req UpdateHostingRulesRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	agent, err := agents.GetAgentByID(c.Request.Context(), agentID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "agent not found"})
		return
	}

	uid, _ := uuid.Parse(userID)
	if agent.UserID != uid {
		c.JSON(http.StatusForbidden, gin.H{"error": "not authorized"})
		return
	}

	// TODO: 实现真正的托管规则更新
	c.JSON(http.StatusOK, gin.H{"message": "hosting rules updated"})
}
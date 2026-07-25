package handlers

import (
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/conversations"
)

type ConversationHandler struct{}

func NewConversationHandler() *ConversationHandler {
	return &ConversationHandler{}
}

// UpdateGroup 更新群聊信息
func (h *ConversationHandler) UpdateGroup(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	conversationID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	var req UpdateGroupRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request"})
		return
	}

	err = conversations.UpdateGroupInfo(c.Request.Context(), conversationID, uid, req.Name, req.Avatar)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "group updated"})
}

// CreateGroup 创建群聊
func (h *ConversationHandler) CreateGroup(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	var req CreateGroupRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request"})
		return
	}

	// 转换成员 ID
	var memberIDs []uuid.UUID
	for _, id := range req.MemberIDs {
		memberID, err := uuid.Parse(id)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "invalid member id: " + id})
			return
		}
		memberIDs = append(memberIDs, memberID)
	}

	conv, err := conversations.CreateGroupConversation(c.Request.Context(), uid, req.Name, req.Avatar, memberIDs)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":       conv.ID.String(),
		"type":     conv.Type,
		"name":     conv.Name,
		"avatar":   conv.Avatar,
		"owner_id": conv.OwnerID.String(),
	})
}

// GetGroupMembers 获取群成员列表
func (h *ConversationHandler) GetGroupMembers(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	conversationID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	// 检查是否是群成员
	isMember, err := conversations.IsGroupMember(c.Request.Context(), conversationID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	if !isMember {
		c.JSON(http.StatusForbidden, gin.H{"error": "not a group member"})
		return
	}

	members, err := conversations.GetGroupMembers(c.Request.Context(), conversationID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	var memberInfos []map[string]interface{}
	for _, m := range members {
		memberInfo := map[string]interface{}{
			"user_id":   m.UserID.String(),
			"nickname":  m.Nickname,
			"role":      m.Role,
			"joined_at": m.JoinedAt.Format("2006-01-02T15:04:05Z"),
		}
		if m.Avatar != nil {
			memberInfo["avatar"] = *m.Avatar
		}
		memberInfos = append(memberInfos, memberInfo)
	}

	c.JSON(http.StatusOK, gin.H{"members": memberInfos})
}

// AddGroupMembers 添加群成员
func (h *ConversationHandler) AddGroupMembers(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	conversationID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	var req AddGroupMembersRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request"})
		return
	}

	// 转换用户 ID
	var userIDs []uuid.UUID
	for _, id := range req.UserIDs {
		userID, err := uuid.Parse(id)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id: " + id})
			return
		}
		userIDs = append(userIDs, userID)
	}

	err = conversations.AddGroupMembers(c.Request.Context(), conversationID, uid, userIDs)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "members added"})
}

// RemoveGroupMember 移除群成员
func (h *ConversationHandler) RemoveGroupMember(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	conversationID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	targetUserID, err := uuid.Parse(c.Param("user_id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}

	err = conversations.RemoveGroupMember(c.Request.Context(), conversationID, uid, targetUserID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "member removed"})
}

// QuitGroup 退出群聊
func (h *ConversationHandler) QuitGroup(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	conversationID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	err = conversations.QuitGroup(c.Request.Context(), conversationID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "quit group successfully"})
}

// DissolveGroup 解散群聊
func (h *ConversationHandler) DissolveGroup(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}
	uid, _ := uuid.Parse(userID)

	conversationID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid conversation id"})
		return
	}

	err = conversations.DissolveGroup(c.Request.Context(), conversationID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "group dissolved"})
}

type CreateConversationRequest struct {
	Type           string   `json:"type" binding:"required,oneof=direct group"`
	ParticipantIDs []string `json:"participant_ids" binding:"required,min=1"`
}

type CreateGroupRequest struct {
	Name      string   `json:"name"`
	Avatar    string   `json:"avatar"`
	MemberIDs []string `json:"member_ids" binding:"required,min=1"`
}

type UpdateGroupRequest struct {
	Name   string `json:"name"`
	Avatar string `json:"avatar"`
}

type AddGroupMembersRequest struct {
	UserIDs []string `json:"user_ids" binding:"required,min=1"`
}

// List 获取用户的会话列表
func (h *ConversationHandler) List(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	uid, _ := uuid.Parse(userID)
	
	// 分页参数
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "20"))
	offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))

	convs, err := conversations.ListUserConversations(c.Request.Context(), uid, limit, offset)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"data": convs})
}

// Create 创建新会话
func (h *ConversationHandler) Create(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req CreateConversationRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	participantIDs := make([]uuid.UUID, 0, len(req.ParticipantIDs))
	for _, id := range req.ParticipantIDs {
		pid, err := uuid.Parse(id)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "invalid participant id"})
			return
		}
		participantIDs = append(participantIDs, pid)
	}

	conv, err := conversations.CreateConversation(c.Request.Context(), req.Type, uid, participantIDs)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":   conv.ID.String(),
		"type": conv.Type,
		"mode": conv.Mode,
	})
}

// GetOrCreateDirect 获取或创建私聊会话
func (h *ConversationHandler) GetOrCreateDirect(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req struct {
		FriendID string `json:"friend_id" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	friendUID, err := uuid.Parse(req.FriendID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid friend id"})
		return
	}

	conv, err := conversations.GetOrCreateDirectConversation(c.Request.Context(), uid, friendUID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"id":   conv.ID.String(),
		"type": conv.Type,
		"mode": conv.Mode,
	})
}

// Get 获取会话详情
func (h *ConversationHandler) Get(c *gin.Context) {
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

	// 检查用户是否是参与者
	isParticipant, err := conversations.IsParticipant(c.Request.Context(), convID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	if !isParticipant {
		c.JSON(http.StatusForbidden, gin.H{"error": "not a participant"})
		return
	}

	conv, err := conversations.GetConversationByID(c.Request.Context(), convID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "conversation not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"id":             conv.ID.String(),
		"type":           conv.Type,
		"mode":           conv.Mode,
		"host_agent_id":  conv.HostAgentID,
		"state":          conv.State,
		"created_at":     conv.CreatedAt,
		"updated_at":     conv.UpdatedAt,
	})
}

// UpdateHosting 更新会话托管设置
func (h *ConversationHandler) UpdateHosting(c *gin.Context) {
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

	var req struct {
		Mode        string  `json:"mode" binding:"required,oneof=human hosted paused"`
		HostAgentID *string `json:"host_agent_id"`
	}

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

	var hostAgentID *uuid.UUID
	if req.HostAgentID != nil {
		id, _ := uuid.Parse(*req.HostAgentID)
		hostAgentID = &id
	}

	err = conversations.UpdateConversationMode(c.Request.Context(), convID, req.Mode, hostAgentID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "hosting updated"})
}

// GetBriefing 获取会话简报
func (h *ConversationHandler) GetBriefing(c *gin.Context) {
	// TODO: 实现真正的简报生成逻辑
	c.JSON(http.StatusOK, gin.H{
		"summary":      "今日有3条新消息",
		"action_items": []string{"回复消息", "确认安排"},
	})
}

// Update 更新会话（置顶、免打扰等）
func (h *ConversationHandler) Update(c *gin.Context) {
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

	var req struct {
		Pinned *bool `json:"pinned"`
		Muted  *bool `json:"muted"`
	}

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

	updates := make(map[string]interface{})
	if req.Pinned != nil {
		updates["pinned"] = *req.Pinned
	}
	if req.Muted != nil {
		updates["muted"] = *req.Muted
	}

	if len(updates) > 0 {
		err = conversations.UpdateConversation(c.Request.Context(), convID, updates)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			return
		}
	}

	c.JSON(http.StatusOK, gin.H{"message": "updated"})
}

// Delete 删除会话
func (h *ConversationHandler) Delete(c *gin.Context) {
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

	err = conversations.DeleteConversation(c.Request.Context(), convID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "deleted"})
}
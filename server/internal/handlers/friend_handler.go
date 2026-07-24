package handlers

import (
	"encoding/json"
	"log"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"

	"aimessage/internal/auth"
	"aimessage/internal/friendships"
	"aimessage/internal/websocket"
	"aimessage/pkg/database"
)

type FriendHandler struct {
	hub *websocket.Hub
}

func NewFriendHandler(hub *websocket.Hub) *FriendHandler {
	return &FriendHandler{hub: hub}
}

type SendFriendRequest struct {
	FriendID string `json:"friend_id" binding:"required"`
	Message  string `json:"message"`
}

type UpdateFriendshipRequest struct {
	Alias string `json:"alias"`
}

// SearchUsers 搜索用户（添加好友）
func (h *FriendHandler) SearchUsers(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	query := c.Query("q")
	if query == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "query required"})
		return
	}

	users, err := friendships.SearchUsers(c.Request.Context(), query, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"users": users})
}

// SendRequest 发送好友申请
func (h *FriendHandler) SendRequest(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var req SendFriendRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	friendID, err := uuid.Parse(req.FriendID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid friend id"})
		return
	}

	requestID, err := friendships.SendFriendRequest(c.Request.Context(), uid, friendID, req.Message)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// 获取发送者昵称
	var senderNickname string
	err = database.Pool.QueryRow(c.Request.Context(),
		"SELECT nickname FROM users WHERE id = $1",
		uid,
	).Scan(&senderNickname)
	if err != nil {
		senderNickname = "用户"
	}

	// 通过 WebSocket 实时通知接收方
	if h.hub != nil {
		notification := map[string]interface{}{
			"type":          "friend_request",
			"request_id":    requestID.String(),
			"sender_id":     userID,
			"sender_name":   senderNickname,
			"message":       req.Message,
			"created_at":    time.Now().Format(time.RFC3339),
		}
		
		notificationBytes, _ := json.Marshal(notification)
		log.Printf("[Friend] Sending WebSocket notification to user %s: %s", friendID, string(notificationBytes))
		
		if !h.hub.SendToUser(friendID.String(), notificationBytes) {
			// 用户离线，存储离线通知
			log.Printf("[Friend] User %s is offline, notification not delivered", friendID)
		} else {
			log.Printf("[Friend] Notification sent successfully to user %s", friendID)
		}
	} else {
		log.Printf("[Friend] Hub is nil, cannot send notification")
	}

	c.JSON(http.StatusCreated, gin.H{
		"request_id": requestID.String(),
		"status":     "pending",
	})
}

// ListRequests 获取好友申请列表
func (h *FriendHandler) ListRequests(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	uid, _ := uuid.Parse(userID)
	requests, err := friendships.ListFriendRequests(c.Request.Context(), uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"requests": requests})
}

// AcceptRequest 接受好友申请
func (h *FriendHandler) AcceptRequest(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	requestID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request id"})
		return
	}

	uid, _ := uuid.Parse(userID)
	friendshipID, err := friendships.AcceptFriendRequest(c.Request.Context(), requestID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"friendship_id": friendshipID.String(),
		"status":        "accepted",
	})
}

// RejectRequest 拒绝好友申请
func (h *FriendHandler) RejectRequest(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	requestID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request id"})
		return
	}

	uid, _ := uuid.Parse(userID)
	err = friendships.RejectFriendRequest(c.Request.Context(), requestID, uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "rejected"})
}

// ListFriends 获取好友列表
func (h *FriendHandler) ListFriends(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	uid, _ := uuid.Parse(userID)
	friends, err := friendships.ListFriends(c.Request.Context(), uid)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"friends": friends})
}

// UpdateFriendship 更新好友关系（设置备注）
func (h *FriendHandler) UpdateFriendship(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	friendID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid friend id"})
		return
	}

	var req UpdateFriendshipRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	uid, _ := uuid.Parse(userID)
	err = friendships.UpdateFriendAlias(c.Request.Context(), uid, friendID, req.Alias)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "updated"})
}

// DeleteFriendship 删除好友
func (h *FriendHandler) DeleteFriendship(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	friendID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid friend id"})
		return
	}

	uid, _ := uuid.Parse(userID)
	err = friendships.DeleteFriend(c.Request.Context(), uid, friendID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "deleted"})
}
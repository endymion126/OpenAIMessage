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

	// 检查是否是自动接受（返回的是对方请求的ID）
	// 通过查询状态判断是否已经是好友
	var isAccepted bool
	err = database.Pool.QueryRow(c.Request.Context(),
		`SELECT EXISTS(SELECT 1 FROM friendships WHERE user_id = $1 AND friend_id = $2 AND status = 'accepted')`,
		uid, friendID,
	).Scan(&isAccepted)

	if isAccepted {
		// 自动建立好友关系，通知双方
		log.Printf("[Friend] Auto-accepted: user %s and friend %s are now friends", userID, friendID)
		
		if h.hub != nil {
			// 查询对方的昵称
			var friendNickname string
			err = database.Pool.QueryRow(c.Request.Context(),
				"SELECT nickname FROM users WHERE id = $1",
				friendID,
			).Scan(&friendNickname)
			if err != nil {
				friendNickname = "用户"
			}

			// 通知发送者（当前用户）
			notification := map[string]interface{}{
				"type":        "friend_auto_accepted",
				"friend_id":   friendID.String(),
				"friend_name": friendNickname,
				"created_at":  time.Now().Format(time.RFC3339),
			}
			notificationBytes, _ := json.Marshal(notification)
			log.Printf("[Friend] Sending friend_auto_accepted to sender %s: %s", userID, string(notificationBytes))
			h.hub.SendToUser(userID, notificationBytes)

			// 通知接收方（对方）
			notification2 := map[string]interface{}{
				"type":        "friend_auto_accepted",
				"friend_id":   userID,
				"friend_name": senderNickname,
				"request_id":  requestID.String(), // 对方请求的ID，用于从列表移除
				"created_at":  time.Now().Format(time.RFC3339),
			}
			notification2Bytes, _ := json.Marshal(notification2)
			log.Printf("[Friend] Sending friend_auto_accepted to friend %s: %s", friendID, string(notification2Bytes))
			h.hub.SendToUser(friendID.String(), notification2Bytes)
		}

		c.JSON(http.StatusCreated, gin.H{
			"request_id": requestID.String(),
			"status":     "accepted",
			"message":    "好友已添加",
		})
		return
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
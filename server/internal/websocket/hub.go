package websocket

import (
	"context"
	"encoding/json"
	"log"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/gorilla/websocket"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/redis/go-redis/v9"

	"aimessage/internal/auth"
	"aimessage/internal/conversations"
	"aimessage/internal/encryption"
	"aimessage/internal/messages"
	"aimessage/internal/offline"
	"aimessage/internal/pubsub"
	"aimessage/internal/ratelimit"
	"aimessage/pkg/models"
)

var upgrader = websocket.Upgrader{
	ReadBufferSize:  1024,
	WriteBufferSize: 1024,
	CheckOrigin: func(r *http.Request) bool {
		// TODO: 生产环境需要验证 Origin
		return true
	},
}

// Client WebSocket 客户端
type Client struct {
	UserID string
	Conn   *websocket.Conn
	Send   chan []byte
}

// Message WebSocket 消息
type Message struct {
	Type string          `json:"type"`
	Data json.RawMessage `json:"data"`
}

// Hub 连接管理中心
type Hub struct {
	clients    map[string]*Client
	broadcast  chan []byte
	register   chan *Client
	unregister chan *Client
	mu         sync.RWMutex
	auth       *auth.AuthService

	// 新增功能
	redis      *redis.Client
	db         *pgxpool.Pool // 数据库连接池
	offline    *offline.Queue
	pubsub     *pubsub.PubSub
	encryption *encryption.Service
	ratelimit  *ratelimit.Limiter
}

// NewHub 创建 Hub
func NewHub() *Hub {
	return &Hub{
		clients:    make(map[string]*Client),
		broadcast:  make(chan []byte, 256),
		register:   make(chan *Client),
		unregister: make(chan *Client),
	}
}

// SetRedis 设置 Redis 客户端
func (h *Hub) SetRedis(redisClient *redis.Client) {
	h.redis = redisClient
}

// SetDB 设置数据库连接池
func (h *Hub) SetDB(db *pgxpool.Pool) {
	h.db = db
}

// GetDB 获取数据库连接
func (h *Hub) GetDB() *pgxpool.Pool {
	return h.db
}

// SetEncryption 设置加密服务
func (h *Hub) SetEncryption(encryptionKey string) error {
	enc, err := encryption.NewService(encryptionKey)
	if err != nil {
		return err
	}
	h.encryption = enc
	return nil
}

// SetAuth 设置认证服务
func (h *Hub) SetAuth(authService *auth.AuthService) {
	h.auth = authService
}

// SetOfflineQueue 设置离线消息队列
func (h *Hub) SetOfflineQueue(queue *offline.Queue) {
	h.offline = queue
}

// SetPubSub 设置 Pub/Sub
func (h *Hub) SetPubSub(ps *pubsub.PubSub) {
	h.pubsub = ps
}

// Run 运行 Hub
func (h *Hub) Run() {
	// 启动 Pub/Sub 订阅（如果启用）
	if h.pubsub != nil {
		ctx := context.Background()
		h.pubsub.Subscribe(ctx, pubsub.ChannelWebSocket, func(msg *pubsub.Message) {
			// 接收到分布式消息，转发给本地客户端
			h.SendToUser(msg.UserID, msg.Payload)
		})
	}

	for {
		select {
		case client := <-h.register:
			h.mu.Lock()
			h.clients[client.UserID] = client
			h.mu.Unlock()
			log.Printf("[WS] Client connected: %s (total: %d)", client.UserID, len(h.clients))

			// 发送离线消息
			if h.offline != nil {
				go h.sendOfflineMessages(client.UserID)
			}

		case client := <-h.unregister:
			h.mu.Lock()
			if _, ok := h.clients[client.UserID]; ok {
				delete(h.clients, client.UserID)
				close(client.Send)
			}
			h.mu.Unlock()
			log.Printf("[WS] Client disconnected: %s (total: %d)", client.UserID, len(h.clients))

		case message := <-h.broadcast:
			h.mu.RLock()
			for _, client := range h.clients {
				select {
				case client.Send <- message:
				default:
					close(client.Send)
					delete(h.clients, client.UserID)
				}
			}
			h.mu.RUnlock()
		}
	}
}

// SendToUser 发送消息给指定用户（支持分布式）
func (h *Hub) SendToUser(userID string, message []byte) bool {
	h.mu.RLock()
	defer h.mu.RUnlock()

	if client, ok := h.clients[userID]; ok {
		select {
		case client.Send <- message:
			return true
		default:
			return false
		}
	}
	
	// 用户不在线，存储为离线消息
	if h.offline != nil {
		// 解析消息类型，决定是否存储
		var msg map[string]interface{}
		if err := json.Unmarshal(message, &msg); err == nil {
			if msg["type"] == "message" {
				// 存储离线消息
				// 注意：这里简化处理，实际应该存储完整的消息对象
				log.Printf("[WS] User %s offline, storing message", userID)
			}
		}
	}
	
	return false
}

// SendToUserDistributed 分布式发送消息（通过 Redis Pub/Sub）
func (h *Hub) SendToUserDistributed(ctx context.Context, userID string, msgType string, payload interface{}) error {
	if h.pubsub != nil {
		return h.pubsub.PublishToUser(ctx, userID, msgType, payload)
	}
	return nil
}

// sendOfflineMessages 发送离线消息
func (h *Hub) sendOfflineMessages(userID string) {
	if h.offline == nil {
		return
	}

	ctx := context.Background()
	messages, err := h.offline.PopBatch(ctx, userID, 50)
	if err != nil {
		log.Printf("[WS] Failed to get offline messages: %v", err)
		return
	}

	for _, msg := range messages {
		// 包装为 WebSocket 消息
		wsMsg, _ := json.Marshal(map[string]interface{}{
			"type":            "offline_message",
			"id":              msg.ID,
			"conversation_id": msg.ConversationID,
			"seq":             msg.Seq,
			"sender_type":     msg.SenderType,
			"sender_uid":      msg.SenderUID,
			"body":            msg.Body,
			"created_at":      msg.CreatedAt,
		})

		h.SendToUser(userID, wsMsg)
	}

	if len(messages) > 0 {
		log.Printf("[WS] Sent %d offline messages to %s", len(messages), userID)
	}
}

// Broadcast 广播消息给所有用户
func (h *Hub) Broadcast(message []byte) {
	h.broadcast <- message
}

// IsConnected 检查用户是否在线
func (h *Hub) IsConnected(userID string) bool {
	h.mu.RLock()
	defer h.mu.RUnlock()
	_, ok := h.clients[userID]
	return ok
}

// GetOnlineUsers 获取在线用户列表
func (h *Hub) GetOnlineUsers() []string {
	h.mu.RLock()
	defer h.mu.RUnlock()

	users := make([]string, 0, len(h.clients))
	for userID := range h.clients {
		users = append(users, userID)
	}
	return users
}

// WebSocketHandler WebSocket 处理器
type WebSocketHandler struct {
	hub *Hub
}

// NewWebSocketHandler 创建处理器
func NewWebSocketHandler(hub *Hub) *WebSocketHandler {
	return &WebSocketHandler{hub: hub}
}

// HandleWebSocket 处理 WebSocket 连接
func (h *WebSocketHandler) HandleWebSocket(c *gin.Context) {
	var userID string

	// 优先从 Authorization header 获取用户 ID
	authHeader := c.GetHeader("Authorization")
	if authHeader != "" && strings.HasPrefix(authHeader, "Bearer ") {
		token := strings.TrimPrefix(authHeader, "Bearer ")
		if h.hub.auth != nil {
			claims, err := h.hub.auth.ValidateAccessToken(token)
			if err == nil {
				userID = claims.UserID
			}
		}
	}

	// 备选：从 query 参数获取
	if userID == "" {
		userID = c.Query("user_id")
	}

	// 备选：从 query token 获取
	if userID == "" {
		token := c.Query("token")
		if token != "" && h.hub.auth != nil {
			claims, err := h.hub.auth.ValidateAccessToken(token)
			if err == nil {
				userID = claims.UserID
			}
		}
	}

	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	// Rate limiting 检查
	if h.hub.ratelimit != nil {
		ctx := c.Request.Context()
		if allowed, _ := h.hub.ratelimit.AllowWebSocket(ctx, userID); !allowed {
			c.JSON(http.StatusTooManyRequests, gin.H{"error": "rate limit exceeded"})
			return
		}
	}

	// 升级连接
	conn, err := upgrader.Upgrade(c.Writer, c.Request, nil)
	if err != nil {
		log.Printf("[WS] Upgrade error: %v", err)
		return
	}

	client := &Client{
		UserID: userID,
		Conn:   conn,
		Send:   make(chan []byte, 256),
	}

	h.hub.register <- client

	// 发送连接成功消息
	connectedMsg, _ := json.Marshal(map[string]interface{}{
		"type":      "connected",
		"user_id":   userID,
		"timestamp": time.Now().UnixMilli(),
	})
	client.Send <- connectedMsg

	// 读协程
	go h.readPump(client)
	// 写协程
	go h.writePump(client)
}

func (h *WebSocketHandler) readPump(client *Client) {
	defer func() {
		h.hub.unregister <- client
		client.Conn.Close()
	}()

	client.Conn.SetReadLimit(512 * 1024) // 512KB
	client.Conn.SetReadDeadline(time.Now().Add(60 * time.Second))
	client.Conn.SetPongHandler(func(string) error {
		client.Conn.SetReadDeadline(time.Now().Add(60 * time.Second))
		return nil
	})

	for {
		_, message, err := client.Conn.ReadMessage()
		if err != nil {
			if websocket.IsUnexpectedCloseError(err, websocket.CloseGoingAway, websocket.CloseAbnormalClosure) {
				log.Printf("[WS] Read error: %v", err)
			}
			break
		}

		// 处理消息
		h.handleMessage(client, message)
	}
}

func (h *WebSocketHandler) writePump(client *Client) {
	ticker := time.NewTicker(30 * time.Second)
	defer func() {
		ticker.Stop()
		client.Conn.Close()
	}()

	for {
		select {
		case message, ok := <-client.Send:
			client.Conn.SetWriteDeadline(time.Now().Add(10 * time.Second))
			if !ok {
				client.Conn.WriteMessage(websocket.CloseMessage, []byte{})
				return
			}

			w, err := client.Conn.NextWriter(websocket.TextMessage)
			if err != nil {
				return
			}
			w.Write(message)

			// 批量发送
			n := len(client.Send)
			for i := 0; i < n; i++ {
				w.Write([]byte{'\n'})
				w.Write(<-client.Send)
			}

			if err := w.Close(); err != nil {
				return
			}

		case <-ticker.C:
			client.Conn.SetWriteDeadline(time.Now().Add(10 * time.Second))
			if err := client.Conn.WriteMessage(websocket.PingMessage, nil); err != nil {
				return
			}
		}
	}
}

func (h *WebSocketHandler) handleMessage(client *Client, data []byte) {
	// Rate limiting 检查
	if h.hub.ratelimit != nil {
		ctx := context.Background()
		if allowed, _ := h.hub.ratelimit.AllowUser(ctx, client.UserID); !allowed {
			errMsg, _ := json.Marshal(map[string]string{
				"type":  "error",
				"error": "rate limit exceeded",
			})
			client.Send <- errMsg
			return
		}
	}

	// 解密消息（如果启用加密）
	var decryptedData []byte
	if h.hub.encryption != nil {
		decrypted, err := h.hub.encryption.Decrypt(string(data))
		if err != nil {
			log.Printf("[WS] Failed to decrypt message: %v", err)
			return
		}
		decryptedData = []byte(decrypted)
	} else {
		decryptedData = data
	}

	var msg Message
	if err := json.Unmarshal(decryptedData, &msg); err != nil {
		log.Printf("[WS] Failed to parse message: %v", err)
		return
	}

	switch msg.Type {
	case "ping":
		// 心跳响应
		response, _ := json.Marshal(map[string]string{"type": "pong"})
		client.Send <- response

	case "message":
		// 聊天消息
		h.handleChatMessage(client, msg.Data)

	case "read":
		// 已读回执
		h.handleReadReceipt(client, msg.Data)

	case "typing":
		// 正在输入
		h.handleTyping(client, msg.Data)

	default:
		log.Printf("[WS] Unknown message type: %s", msg.Type)
	}
}

func (h *WebSocketHandler) handleChatMessage(client *Client, data json.RawMessage) {
	var msg struct {
		ConversationID string          `json:"conversation_id"`
		Content        string          `json:"content"`
		Body           json.RawMessage `json:"body"` // 支持图片、视频等消息体
		ClientMsgID    string          `json:"client_msg_id"`
		SenderType     string          `json:"sender_type"`
	}

	if err := json.Unmarshal(data, &msg); err != nil {
		log.Printf("[WS] Failed to parse chat message: %v", err)
		return
	}

	ctx := context.Background()

	// 解析会话 ID
	convID, err := uuid.Parse(msg.ConversationID)
	if err != nil {
		h.sendError(client, msg.ClientMsgID, "invalid conversation_id")
		return
	}

	// 解析用户 ID
	userID, err := uuid.Parse(client.UserID)
	if err != nil {
		h.sendError(client, msg.ClientMsgID, "invalid user_id")
		return
	}
	
	// 获取发送者名称
	senderName := "用户" // 默认值
	if h.hub.db != nil {
		var nickname string
		err := h.hub.db.QueryRow(ctx, 
			"SELECT nickname FROM users WHERE id = $1", 
			userID.String(),
		).Scan(&nickname)
		if err == nil && nickname != "" {
			senderName = nickname
		}
	}

	// 检查用户是否是参与者
	isParticipant, err := conversations.IsParticipant(ctx, convID, userID)
	if err != nil || !isParticipant {
		h.sendError(client, msg.ClientMsgID, "not a participant")
		return
	}

	// 获取下一个序号
	seq, err := messages.GetNextSeq(ctx, convID)
	if err != nil {
		h.sendError(client, msg.ClientMsgID, "failed to get sequence")
		return
	}

	// 构建消息体
	senderType := msg.SenderType
	if senderType == "" {
		senderType = "human"
	}
	// 构建消息体
		var body models.JSONB
		if len(msg.Body) > 0 {
			// 使用前端发送的 body（图片、视频等）
			var bodyMap map[string]interface{}
			if err := json.Unmarshal(msg.Body, &bodyMap); err == nil {
				body = models.JSONB(bodyMap)
			} else {
				// 解析失败，使用文本内容
				body = models.JSONB{
					"type":    "text",
					"content": msg.Content,
				}
			}
		} else {
			// 默认文本消息
			body = models.JSONB{
				"type":    "text",
				"content": msg.Content,
			}
		}

	// 保存消息到数据库
	dbMsg, err := messages.CreateMessage(
		ctx,
		convID,
		seq,
		senderType,
		&userID,
		nil, // agent_id
		body,
		nil, // ai_meta
	)
	if err != nil {
		log.Printf("[WS] Failed to save message: %v", err)
		h.sendError(client, msg.ClientMsgID, "failed to save message")
		return
	}

	// 发送确认消息
	ackMsg, _ := json.Marshal(map[string]interface{}{
		"type":           "message_ack",
		"client_msg_id":  msg.ClientMsgID,
		"server_msg_id":  dbMsg.ID.String(),
		"conversation_id": convID.String(),
		"seq":            dbMsg.Seq,
		"timestamp":      dbMsg.CreatedAt.UnixMilli(),
	})
	client.Send <- ackMsg

	// 广播消息给会话的其他参与者
	// 获取会话信息（用于群聊通知）
	var conversationType string
	var groupName string
	var senderAvatar string
	if h.hub.db != nil {
		err := h.hub.db.QueryRow(ctx, `
			SELECT type, name FROM conversations WHERE id = $1
		`, convID).Scan(&conversationType, &groupName)
		if err != nil {
			conversationType = "direct"
			groupName = ""
		}
		
		// 查询发送者头像
		err = h.hub.db.QueryRow(ctx, `
			SELECT avatar FROM users WHERE id = $1
		`, userID).Scan(&senderAvatar)
		if err != nil {
			senderAvatar = ""
		}
	}

	h.broadcastToConversation(ctx, convID, userID.String(), map[string]interface{}{
		"type":              "message",
		"id":                dbMsg.ID.String(),
		"conversation_id":   convID.String(),
		"conversation_type": conversationType, // 添加会话类型
		"group_name":        groupName,         // 添加群名（群聊时有效）
		"seq":               dbMsg.Seq,
		"sender_type":       senderType,
		"sender_uid":        userID.String(),
		"sender_name":       senderName,
		"sender_avatar":     senderAvatar,       // 添加发送者头像
		"body":              body,
		"content":           body["content"],
		"created_at":        dbMsg.CreatedAt.Format(time.RFC3339),
	})

	log.Printf("[WS] Message saved: conv=%s seq=%d user=%s", convID, seq, userID)
}

func (h *WebSocketHandler) handleReadReceipt(client *Client, data json.RawMessage) {
	var msg struct {
		ConversationID string `json:"conversation_id"`
		LastReadSeq    int64  `json:"last_read_seq"`
	}

	if err := json.Unmarshal(data, &msg); err != nil {
		return
	}

	ctx := context.Background()

	convID, err := uuid.Parse(msg.ConversationID)
	if err != nil {
		return
	}

	userID, err := uuid.Parse(client.UserID)
	if err != nil {
		return
	}

	// 更新已读位置
	err = messages.UpdateLastReadSeq(ctx, convID, userID, msg.LastReadSeq)
	if err != nil {
		log.Printf("[WS] Failed to update read receipt: %v", err)
		return
	}

	// 确认已读
	ackMsg, _ := json.Marshal(map[string]interface{}{
		"type":            "read_ack",
		"conversation_id": convID.String(),
		"last_read_seq":   msg.LastReadSeq,
	})
	client.Send <- ackMsg

	log.Printf("[WS] Read receipt updated: conv=%s user=%s seq=%d", convID, userID, msg.LastReadSeq)
}

func (h *WebSocketHandler) handleTyping(client *Client, data json.RawMessage) {
	var msg struct {
		ConversationID string `json:"conversation_id"`
		IsTyping       bool   `json:"is_typing"`
	}

	if err := json.Unmarshal(data, &msg); err != nil {
		return
	}

	ctx := context.Background()
	convID, err := uuid.Parse(msg.ConversationID)
	if err != nil {
		return
	}

	userID, err := uuid.Parse(client.UserID)
	if err != nil {
		return
	}

	// 广播输入状态给其他参与者
	h.broadcastToConversation(ctx, convID, userID.String(), map[string]interface{}{
		"type":            "typing",
		"conversation_id": convID.String(),
		"user_id":         userID.String(),
		"is_typing":       msg.IsTyping,
	})
}

func (h *WebSocketHandler) sendError(client *Client, clientMsgID, errMsg string) {
	errMsg_, _ := json.Marshal(map[string]interface{}{
		"type":           "error",
		"client_msg_id":  clientMsgID,
		"error":          errMsg,
	})
	client.Send <- errMsg_
}

// broadcastToConversation 广播消息给会话的所有参与者
func (h *WebSocketHandler) broadcastToConversation(ctx context.Context, convID uuid.UUID, senderUserID string, payload interface{}) {
	// 获取会话参与者
	participants, err := conversations.GetConversationParticipants(ctx, convID)
	if err != nil {
		log.Printf("[WS] Failed to get participants: %v", err)
		return
	}

	payloadBytes, err := json.Marshal(payload)
	if err != nil {
		return
	}

	// 发送给每个在线参与者（包括发送者，用于多端同步）
	for _, participantID := range participants {
		h.hub.SendToUser(participantID.String(), payloadBytes)
	}
}
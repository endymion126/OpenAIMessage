package websocket

import (
	"encoding/json"
	"log"
	"net/http"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/gorilla/websocket"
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

// Run 运行 Hub
func (h *Hub) Run() {
	for {
		select {
		case client := <-h.register:
			h.mu.Lock()
			h.clients[client.UserID] = client
			h.mu.Unlock()
			log.Printf("Client connected: %s", client.UserID)

		case client := <-h.unregister:
			h.mu.Lock()
			if _, ok := h.clients[client.UserID]; ok {
				delete(h.clients, client.UserID)
				close(client.Send)
			}
			h.mu.Unlock()
			log.Printf("Client disconnected: %s", client.UserID)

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

// SendToUser 发送消息给指定用户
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
	return false
}

// Broadcast 广播消息给所有用户
func (h *Hub) Broadcast(message []byte) {
	h.broadcast <- message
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
	// 从 query 或 token 获取用户 ID
	userID := c.Query("user_id")
	if userID == "" {
		userID = "anonymous_" + time.Now().Format("20060102150405")
	}

	// 升级连接
	conn, err := upgrader.Upgrade(c.Writer, c.Request, nil)
	if err != nil {
		log.Printf("WebSocket upgrade error: %v", err)
		return
	}

	client := &Client{
		UserID: userID,
		Conn:   conn,
		Send:   make(chan []byte, 256),
	}

	h.hub.register <- client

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
				log.Printf("Read error: %v", err)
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
	var msg Message
	if err := json.Unmarshal(data, &msg); err != nil {
		log.Printf("Failed to parse message: %v", err)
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

	default:
		log.Printf("Unknown message type: %s", msg.Type)
	}
}

func (h *WebSocketHandler) handleChatMessage(client *Client, data json.RawMessage) {
	var msg struct {
		ConversationID string `json:"conversation_id"`
		Content        string `json:"content"`
		ClientMsgID    string `json:"client_msg_id"`
	}

	if err := json.Unmarshal(data, &msg); err != nil {
		return
	}

	// TODO: 保存消息到数据库
	// TODO: 转发给其他参与者
	// TODO: 如果会话被托管，触发 Agent 处理

	response, _ := json.Marshal(map[string]interface{}{
		"type":           "message_ack",
		"client_msg_id":  msg.ClientMsgID,
		"server_msg_id":  "msg_" + time.Now().Format("20060102150405"),
		"timestamp":      time.Now().UnixMilli(),
	})
	client.Send <- response
}

func (h *WebSocketHandler) handleReadReceipt(client *Client, data json.RawMessage) {
	var msg struct {
		ConversationID string `json:"conversation_id"`
		LastReadSeq    int64  `json:"last_read_seq"`
	}

	if err := json.Unmarshal(data, &msg); err != nil {
		return
	}

	// TODO: 更新已读位置
}
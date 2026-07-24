package pubsub

import (
	"context"
	"encoding/json"
	"log"

	"github.com/redis/go-redis/v9"
)

const (
	// WebSocket 消息频道
	ChannelWebSocket = "ws:messages"
)

// Message 发布的消息结构
type Message struct {
	UserID  string          `json:"user_id"`
	Type    string          `json:"type"`
	Payload json.RawMessage `json:"payload"`
}

// PubSub Redis Pub/Sub 实现
type PubSub struct {
	redis    *redis.Client
	handlers map[string]func(*Message)
}

// New 创建 Pub/Sub 实例
func New(redisClient *redis.Client) *PubSub {
	return &PubSub{
		redis:    redisClient,
		handlers: make(map[string]func(*Message)),
	}
}

// Subscribe 订阅频道
func (ps *PubSub) Subscribe(ctx context.Context, channel string, handler func(*Message)) error {
	ps.handlers[channel] = handler

	pubsub := ps.redis.Subscribe(ctx, channel)
	
	// 启动订阅协程
	go func() {
		ch := pubsub.Channel()
		for {
			select {
			case <-ctx.Done():
				pubsub.Close()
				return
			case msg, ok := <-ch:
				if !ok {
					return
				}
				ps.handleMessage(msg)
			}
		}
	}()

	return nil
}

// Publish 发布消息
func (ps *PubSub) Publish(ctx context.Context, channel string, msg *Message) error {
	data, err := json.Marshal(msg)
	if err != nil {
		return err
	}
	return ps.redis.Publish(ctx, channel, data).Err()
}

// PublishToUser 向指定用户发布消息
func (ps *PubSub) PublishToUser(ctx context.Context, userID string, msgType string, payload interface{}) error {
	payloadBytes, err := json.Marshal(payload)
	if err != nil {
		return err
	}

	msg := &Message{
		UserID:  userID,
		Type:    msgType,
		Payload: payloadBytes,
	}

	return ps.Publish(ctx, ChannelWebSocket, msg)
}

// handleMessage 处理接收到的消息
func (ps *PubSub) handleMessage(msg *redis.Message) {
	var wsMsg Message
	if err := json.Unmarshal([]byte(msg.Payload), &wsMsg); err != nil {
		log.Printf("[PubSub] Failed to unmarshal message: %v", err)
		return
	}

	// 调用注册的处理器
	if handler, ok := ps.handlers[msg.Channel]; ok {
		handler(&wsMsg)
	}
}

// Close 关闭 Pub/Sub
func (ps *PubSub) Close() error {
	return ps.redis.Close()
}
package ratelimit

import (
	"context"
	"strconv"
	"time"

	"github.com/redis/go-redis/v9"
)

// Limiter 限流器
type Limiter struct {
	redis   *redis.Client
	enabled bool
}

// Config 限流配置
type Config struct {
	Enabled      bool
	GlobalLimit  int           // 全局每秒限制
	UserLimit    int           // 用户每秒限制
	Window       time.Duration // 统计窗口
	Burst        int           // 突发流量上限
}

// NewLimiter 创建限流器
func NewLimiter(redisClient *redis.Client, enabled bool) *Limiter {
	return &Limiter{
		redis:   redisClient,
		enabled: enabled,
	}
}

// AllowGlobal 检查全局请求限制
func (l *Limiter) AllowGlobal(ctx context.Context) (bool, error) {
	if !l.enabled {
		return true, nil
	}

	key := "ratelimit:global"
	return l.checkRateLimit(ctx, key, 1000, 1*time.Second)
}

// AllowUser 检查用户请求限制
func (l *Limiter) AllowUser(ctx context.Context, userID string) (bool, error) {
	if !l.enabled {
		return true, nil
	}

	key := "ratelimit:user:" + userID
	return l.checkRateLimit(ctx, key, 100, 1*time.Second)
}

// AllowMessage 检查消息发送限制
func (l *Limiter) AllowMessage(ctx context.Context, userID string) (bool, error) {
	if !l.enabled {
		return true, nil
	}

	key := "ratelimit:message:" + userID
	// 每秒最多 10 条消息
	return l.checkRateLimit(ctx, key, 10, 1*time.Second)
}

// AllowWebSocket 检查 WebSocket 连接限制
func (l *Limiter) AllowWebSocket(ctx context.Context, userID string) (bool, error) {
	if !l.enabled {
		return true, nil
	}

	key := "ratelimit:ws:" + userID
	// 每分钟最多 10 次连接
	return l.checkRateLimit(ctx, key, 10, 1*time.Minute)
}

// checkRateLimit 检查速率限制（滑动窗口）
func (l *Limiter) checkRateLimit(ctx context.Context, key string, limit int, window time.Duration) (bool, error) {
	now := time.Now().UnixNano()
	windowStart := now - int64(window)

	// 使用事务
	pipe := l.redis.Pipeline()

	// 移除过期的请求
	pipe.ZRemRangeByScore(ctx, key, "0", strconv.FormatInt(windowStart, 10))

	// 获取当前请求数
	countCmd := pipe.ZCard(ctx, key)

	// 添加当前请求
	pipe.ZAdd(ctx, key, redis.Z{Score: float64(now), Member: now})

	// 设置过期时间
	pipe.Expire(ctx, key, window)

	_, err := pipe.Exec(ctx)
	if err != nil {
		return false, err
	}

	count, err := countCmd.Result()
	if err != nil {
		return false, err
	}

	// 检查是否超限
	return count < int64(limit), nil
}

// GetUserStats 获取用户请求统计
func (l *Limiter) GetUserStats(ctx context.Context, userID string) (map[string]int64, error) {
	stats := make(map[string]int64)

	// 全局统计
	globalCount, _ := l.redis.ZCard(ctx, "ratelimit:global").Result()
	stats["global"] = globalCount

	// 用户统计
	userCount, _ := l.redis.ZCard(ctx, "ratelimit:user:"+userID).Result()
	stats["user"] = userCount

	// 消息统计
	msgCount, _ := l.redis.ZCard(ctx, "ratelimit:message:"+userID).Result()
	stats["message"] = msgCount

	return stats, nil
}

// Reset 重置限制
func (l *Limiter) Reset(ctx context.Context, key string) error {
	return l.redis.Del(ctx, key).Err()
}

// ResetUser 重置用户限制
func (l *Limiter) ResetUser(ctx context.Context, userID string) error {
	keys := []string{
		"ratelimit:user:" + userID,
		"ratelimit:message:" + userID,
		"ratelimit:ws:" + userID,
	}

	pipe := l.redis.Pipeline()
	for _, key := range keys {
		pipe.Del(ctx, key)
	}
	_, err := pipe.Exec(ctx)
	return err
}

// TokenBucket 令牌桶算法实现
type TokenBucket struct {
	redis   *redis.Client
	key     string
	capacity int
	rate     time.Duration // 每个令牌生成间隔
}

// NewTokenBucket 创建令牌桶
func NewTokenBucket(redisClient *redis.Client, key string, capacity int, rate time.Duration) *TokenBucket {
	return &TokenBucket{
		redis:    redisClient,
		key:      key,
		capacity: capacity,
		rate:     rate,
	}
}

// Allow 检查是否有可用令牌
func (tb *TokenBucket) Allow(ctx context.Context) (bool, error) {
	now := time.Now().UnixNano()

	// 获取当前令牌数
	result, err := tb.redis.Get(ctx, tb.key).Int64()
	if err != nil && err != redis.Nil {
		return false, err
	}

	tokens := result

	// 如果桶为空，尝试补充令牌
	if tokens == 0 {
		// 检查上次更新时间
		lastUpdate, err := tb.redis.Get(ctx, tb.key+":last").Int64()
		if err != nil && err != redis.Nil {
			return false, err
		}

		// 计算应该补充的令牌数
		elapsed := time.Duration(now - lastUpdate)
		newTokens := int(elapsed / tb.rate)
		
		if newTokens > 0 {
			// 补充令牌，但不超过容量
			if newTokens > tb.capacity {
				newTokens = tb.capacity
			}
			tokens = int64(newTokens)
			
			// 更新令牌数和更新时间
			tb.redis.Set(ctx, tb.key, tokens, 0)
			tb.redis.Set(ctx, tb.key+":last", now, 0)
		}
	}

	// 如果有令牌，消费一个
	if tokens > 0 {
		tb.redis.Decr(ctx, tb.key)
		return true, nil
	}

	return false, nil
}
package main

import (
	"context"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/spf13/viper"
	"go.uber.org/zap"

	"aimessage/internal/auth"
	"aimessage/internal/database"
	"aimessage/internal/handlers"
	"aimessage/internal/websocket"
)

func main() {
	// 加载配置
	if err := initConfig(); err != nil {
		log.Fatalf("Failed to load config: %v", err)
	}

	// 初始化日志
	logger, err := initLogger()
	if err != nil {
		log.Fatalf("Failed to init logger: %v", err)
	}
	defer logger.Sync()

	// 连接数据库
	dbCfg := database.NewConfig()
	if err := database.Connect(dbCfg); err != nil {
		logger.Fatal("Failed to connect database", zap.Error(err))
	}
	defer database.Close()
	logger.Info("Database connected")

	// 创建认证服务
	authService := auth.NewAuthService(auth.JWTConfig{
		SecretKey:     viper.GetString("jwt.secret_key"),
		AccessExpiry:  viper.GetDuration("jwt.access_expiry"),
		RefreshExpiry: viper.GetDuration("jwt.refresh_expiry"),
		Issuer:        viper.GetString("jwt.issuer"),
	})

	// 创建 WebSocket Hub
	hub := websocket.NewHub()
	go hub.Run()
	logger.Info("WebSocket hub started")

	// 创建 handlers
	authHandler := handlers.NewAuthHandler(authService)
	wsHandler := websocket.NewWebSocketHandler(hub)

	// 创建 Gin 引擎
	router := gin.New()
	router.Use(gin.Logger(), gin.Recovery())

	// 健康检查
	router.GET("/health", func(c *gin.Context) {
		if err := database.Ping(c.Request.Context()); err != nil {
			c.JSON(http.StatusServiceUnavailable, gin.H{"status": "unhealthy", "error": err.Error()})
			return
		}
		c.JSON(http.StatusOK, gin.H{
			"status":  "ok",
			"version": "0.1.0",
			"time":    time.Now().Format(time.RFC3339),
		})
	})

	// API v1 路由组
	v1 := router.Group("/v1")
	{
		// 认证路由 (无需认证)
		authGroup := v1.Group("/auth")
		{
			authGroup.POST("/send-code", authHandler.SendCode)
			authGroup.POST("/login", authHandler.Login)
			authGroup.POST("/refresh", authHandler.Refresh)
		}

		// 用户路由 (需要认证)
		userGroup := v1.Group("/users")
		userGroup.Use(authService.Middleware())
		{
			userGroup.GET("/me", authHandler.GetMe)
			userGroup.PATCH("/me", authHandler.UpdateMe)
			userGroup.POST("/logout", authHandler.Logout)
		}

		// 会话路由
		convGroup := v1.Group("/conversations")
		convGroup.Use(authService.Middleware())
		{
			convGroup.GET("", listConversations)
			convGroup.POST("", createConversation)
			convGroup.GET("/:id", getConversation)
			convGroup.POST("/:id/messages", sendMessage)
			convGroup.GET("/:id/messages", getMessages)
			convGroup.POST("/:id/hosting", updateHosting)
			convGroup.GET("/:id/briefing", getBriefing)
		}

		// 分身路由
		agentGroup := v1.Group("/agents")
		agentGroup.Use(authService.Middleware())
		{
			agentGroup.GET("", listAgents)
			agentGroup.POST("", createAgent)
			agentGroup.GET("/:id", getAgent)
			agentGroup.PATCH("/:id", updateAgent)
			agentGroup.DELETE("/:id", deleteAgent)
			agentGroup.PUT("/:id/hosting-rules", updateHostingRules)
		}

		// 供应商路由
		providerGroup := v1.Group("/providers")
		providerGroup.Use(authService.Middleware())
		{
			providerGroup.GET("", listProviders)
			providerGroup.POST("", createProvider)
			providerGroup.POST("/:id/keys", createKey)
			providerGroup.DELETE("/:id/keys/:keyId", deleteKey)
		}

		// 轻友圈路由
		momentGroup := v1.Group("/moments")
		momentGroup.Use(authService.Middleware())
		{
			momentGroup.GET("", listMoments)
			momentGroup.POST("", createMoment)
			momentGroup.GET("/drafts", listDrafts)
			momentGroup.POST("/:id/interactions", createInteraction)
		}

		// 用量路由
		v1.GET("/usage/summary", authService.Middleware(), getUsage)
	}

	// WebSocket 路由
	router.GET("/ws", wsHandler.HandleWebSocket)

	// 获取端口
	port := viper.GetString("server.port")
	if port == "" {
		port = "8080"
	}

	// 启动服务器
	srv := &http.Server{
		Addr:         ":" + port,
		Handler:      router,
		ReadTimeout:  10 * time.Second,
		WriteTimeout: 10 * time.Second,
	}

	go func() {
		logger.Info("Starting server on :" + port)
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			logger.Fatal("Failed to start server", zap.Error(err))
		}
	}()

	// 优雅关闭
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	logger.Info("Shutting down server...")

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	if err := srv.Shutdown(ctx); err != nil {
		logger.Fatal("Server forced to shutdown", zap.Error(err))
	}

	logger.Info("Server exited")
}

func initConfig() error {
	viper.SetConfigName("config")
	viper.SetConfigType("yaml")
	viper.AddConfigPath("./configs")
	viper.AddConfigPath(".")
	viper.AutomaticEnv()

	// 默认值
	viper.SetDefault("server.port", "8080")
	viper.SetDefault("server.mode", "development")
	viper.SetDefault("database.host", "localhost")
	viper.SetDefault("database.port", 5432)
	viper.SetDefault("database.user", "aimessage")
	viper.SetDefault("database.password", "aimessage")
	viper.SetDefault("database.name", "aimessage")
	viper.SetDefault("database.ssl_mode", "disable")
	viper.SetDefault("database.max_conns", 20)
	viper.SetDefault("database.min_conns", 5)
	viper.SetDefault("jwt.secret_key", "change-me-in-production")
	viper.SetDefault("jwt.access_expiry", "15m")
	viper.SetDefault("jwt.refresh_expiry", "168h")

	return viper.ReadInConfig()
}

func initLogger() (*zap.Logger, error) {
	mode := viper.GetString("server.mode")
	if mode == "production" {
		return zap.NewProduction()
	}
	return zap.NewDevelopment()
}

// === Handler 存根 (后续实现) ===

func listConversations(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"data": []gin.H{
			{"id": "c_001", "name": "沈知遥", "last_message": "好的，明天见", "unread": 0},
			{"id": "c_002", "name": "林小满", "last_message": "周末露营去哪里？", "unread": 3},
		},
	})
}

func createConversation(c *gin.Context) {
	c.JSON(http.StatusCreated, gin.H{
		"id": "c_new", "name": "新会话",
	})
}

func getConversation(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"id": c.Param("id"), "name": "沈知遥", "mode": "hosted",
	})
}

func sendMessage(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"message_id": "m_001", "seq": 1, "timestamp": time.Now().UnixMilli(),
	})
}

func getMessages(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"data": []gin.H{
			{"seq": 1, "sender": "them", "content": "你好"},
			{"seq": 2, "sender": "me", "content": "你好！"},
		},
	})
}

func updateHosting(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"message": "hosting updated"})
}

func getBriefing(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"summary": "今日沈知遥问了关于项目进度的事",
		"action_items": []string{"回复项目进度", "确认下周会议时间"},
	})
}

func listAgents(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"data": []gin.H{
			{"id": "ag_001", "name": "生活分身", "status": "active"},
			{"id": "ag_002", "name": "商务分身", "status": "active"},
		},
	})
}

func createAgent(c *gin.Context) {
	c.JSON(http.StatusCreated, gin.H{"id": "ag_new", "name": "新分身"})
}

func getAgent(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"id": c.Param("id"), "name": "生活分身", "persona": "你是一个温暖的生活助手...",
	})
}

func updateAgent(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"message": "agent updated"})
}

func deleteAgent(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"message": "agent deleted"})
}

func updateHostingRules(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"message": "hosting rules updated"})
}

func listProviders(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"data": []gin.H{
			{"id": "p_001", "provider": "openai", "label": "工作"},
			{"id": "p_002", "provider": "deepseek", "label": "个人"},
		},
	})
}

func createProvider(c *gin.Context) {
	c.JSON(http.StatusCreated, gin.H{"id": "p_new"})
}

func createKey(c *gin.Context) {
	c.JSON(http.StatusCreated, gin.H{"message": "key created"})
}

func deleteKey(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"message": "key deleted"})
}

func listMoments(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"data": []gin.H{
			{"id": "m_001", "content": "周末露营超开心！", "likes": 12},
		},
	})
}

func createMoment(c *gin.Context) {
	c.JSON(http.StatusCreated, gin.H{"id": "m_new"})
}

func listDrafts(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"data": []gin.H{
			{"id": "d_001", "suggestion": "可以发一张露营的照片"},
		},
	})
}

func createInteraction(c *gin.Context) {
	c.JSON(http.StatusCreated, gin.H{"id": "i_new"})
}

func getUsage(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"tokens":     12345,
		"cost":       1.23,
		"messages":   89,
		"period":     "2024-01",
	})
}
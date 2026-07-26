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
	"github.com/redis/go-redis/v9"
	"github.com/spf13/viper"
	"go.uber.org/zap"

	"aimessage/internal/ai_configs"
	"aimessage/internal/auth"
	"aimessage/internal/handlers"
	"aimessage/internal/offline"
	"aimessage/internal/pubsub"
	"aimessage/internal/websocket"
	"aimessage/pkg/database"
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
	hub.SetAuth(authService)
	hub.SetDB(database.Pool) // 设置数据库连接

	// 初始化 Redis 客户端（如果配置了）
	var redisClient *redis.Client
	if viper.IsSet("redis.host") {
		redisClient = redis.NewClient(&redis.Options{
			Addr:     fmt.Sprintf("%s:%d", viper.GetString("redis.host"), viper.GetInt("redis.port")),
			Password: viper.GetString("redis.password"),
			DB:       viper.GetInt("redis.db"),
		})

		// 测试连接
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		if err := redisClient.Ping(ctx).Err(); err != nil {
			logger.Warn("Redis connection failed, running without Redis", zap.Error(err))
			redisClient = nil
		} else {
			logger.Info("Redis connected")
			hub.SetRedis(redisClient)

			// 初始化离线消息队列
			offlineQueue := offline.NewQueue(redisClient)
			hub.SetOfflineQueue(offlineQueue)

			// 初始化 Pub/Sub（分布式广播）
			ps := pubsub.New(redisClient)
			hub.SetPubSub(ps)
		}
		cancel()
	}

	go hub.Run()
	logger.Info("WebSocket hub started")

	// 创建 handlers
	authHandler := handlers.NewAuthHandler(authService)
	convHandler := handlers.NewConversationHandler()
	msgHandler := handlers.NewMessageHandler(hub)
	agentHandler := handlers.NewAgentHandler()
	providerHandler := handlers.NewProviderHandler()
	momentHandler := handlers.NewMomentHandler()
	wsHandler := websocket.NewWebSocketHandler(hub)
	
	// 创建存储服务
	store, err := handlers.SetupStorage()
	if err != nil {
		logger.Fatal("Failed to setup storage", zap.Error(err))
	}
	uploadHandler := handlers.NewUploadHandler(store, logger)
	aiConfigHandler := handlers.NewAIConfigHandler(ai_configs.NewRepository())
	friendHandler := handlers.NewFriendHandler(hub)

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
			
			// AI配置路由
			userGroup.POST("/me/ai-configs", aiConfigHandler.Create)
			userGroup.GET("/me/ai-configs", aiConfigHandler.List)
			userGroup.GET("/me/ai-configs/:provider_id", aiConfigHandler.Get)
			userGroup.PATCH("/me/ai-configs/:provider_id", aiConfigHandler.Update)
			userGroup.DELETE("/me/ai-configs/:provider_id", aiConfigHandler.Delete)
			
			// 用户搜索路由
			userGroup.GET("/search", friendHandler.SearchUsers)
		}

		// 会话路由
		convGroup := v1.Group("/conversations")
		convGroup.Use(authService.Middleware())
		{
			convGroup.GET("", convHandler.List)
			convGroup.POST("", convHandler.Create)
			convGroup.POST("/direct", convHandler.GetOrCreateDirect)
			convGroup.POST("/group", convHandler.CreateGroup) // 创建群聊
			convGroup.GET("/:id", convHandler.Get)
			convGroup.POST("/:id/messages", msgHandler.Send)
			convGroup.GET("/:id/messages", msgHandler.List)
			convGroup.POST("/:id/hosting", convHandler.UpdateHosting)
			convGroup.GET("/:id/briefing", convHandler.GetBriefing)
			
			// 群聊相关
			convGroup.GET("/:id/members", convHandler.GetGroupMembers)           // 获取成员列表
			convGroup.POST("/:id/members", convHandler.AddGroupMembers)          // 添加成员
			convGroup.DELETE("/:id/members/:user_id", convHandler.RemoveGroupMember) // 移除成员
			convGroup.POST("/:id/quit", convHandler.QuitGroup)                   // 退出群聊
			convGroup.POST("/:id/dissolve", convHandler.DissolveGroup)           // 解散群聊
			convGroup.PATCH("/:id", convHandler.UpdateGroup)              // 更新群聊信息
		}

		// 分身路由
		agentGroup := v1.Group("/agents")
		agentGroup.Use(authService.Middleware())
		{
			agentGroup.GET("", agentHandler.List)
			agentGroup.POST("", agentHandler.Create)
			agentGroup.GET("/:id", agentHandler.Get)
			agentGroup.PATCH("/:id", agentHandler.Update)
			agentGroup.DELETE("/:id", agentHandler.Delete)
			agentGroup.PUT("/:id/hosting-rules", agentHandler.UpdateHostingRules)
		}

		// 供应商路由
		providerGroup := v1.Group("/providers")
		providerGroup.Use(authService.Middleware())
		{
			providerGroup.GET("", providerHandler.List)
			providerGroup.POST("", providerHandler.Create)
			providerGroup.POST("/:id/keys", providerHandler.CreateKey)
			providerGroup.DELETE("/:id/keys/:keyId", providerHandler.DeleteKey)
		}

		// 轻友圈路由
		momentGroup := v1.Group("/moments")
		momentGroup.Use(authService.Middleware())
		{
			momentGroup.GET("", momentHandler.List)
			momentGroup.POST("", momentHandler.Create)
			momentGroup.GET("/drafts", momentHandler.ListDrafts)
			momentGroup.POST("/:id/interactions", momentHandler.CreateInteraction)
			momentGroup.DELETE("/:id/interactions/:iid", momentHandler.DeleteInteraction)
		}

		// 好友路由
		friendGroup := v1.Group("/friends")
		friendGroup.Use(authService.Middleware())
		{
			friendGroup.GET("", friendHandler.ListFriends)
			friendGroup.GET("/search", friendHandler.SearchUsers)
			friendGroup.GET("/requests", friendHandler.ListRequests)
			friendGroup.POST("/request", friendHandler.SendRequest)
			friendGroup.POST("/requests/:id/accept", friendHandler.AcceptRequest)
			friendGroup.POST("/requests/:id/reject", friendHandler.RejectRequest)
			friendGroup.PATCH("/:id", friendHandler.UpdateFriendship)
			friendGroup.DELETE("/:id", friendHandler.DeleteFriendship)
		}

		// 文件上传路由
		uploadGroup := v1.Group("/upload")
		uploadGroup.Use(authService.Middleware())
		{
			uploadGroup.POST("", uploadHandler.Upload)
		}

		// 会话管理路由（补充）
		convGroup.DELETE("/:id", convHandler.Delete)

		// 用量路由
		v1.GET("/usage/summary", authService.Middleware(), getUsage)
	}

	// 静态文件服务（上传的文件）
	storageType := viper.GetString("storage.type")
	if storageType == "local" {
		uploadDir := viper.GetString("storage.local.dir")
		router.Static("/uploads", uploadDir)
		logger.Info("Serving static files", zap.String("path", uploadDir))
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
	
	// 存储配置默认值
	viper.SetDefault("storage.type", "local")
	viper.SetDefault("storage.local.dir", "./uploads")
	viper.SetDefault("storage.local.url_prefix", "http://localhost:8080/uploads")

	return viper.ReadInConfig()
}

func initLogger() (*zap.Logger, error) {
	mode := viper.GetString("server.mode")
	if mode == "production" {
		return zap.NewProduction()
	}
	return zap.NewDevelopment()
}

func getUsage(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"tokens":   0,
		"cost":     0.0,
		"messages": 0,
		"period":   "",
	})
}

package main

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/spf13/viper"
	"go.uber.org/zap"
)

func main() {
	// 加载配置
	if err := initConfig(); err != nil {
		panic(fmt.Sprintf("Failed to load config: %v", err))
	}

	// 初始化日志
	logger, err := initLogger()
	if err != nil {
		panic(fmt.Sprintf("Failed to init logger: %v", err))
	}
	defer logger.Sync()

	// 创建 Gin 引擎
	router := gin.New()
	router.Use(gin.Logger(), gin.Recovery())

	// 健康检查
	router.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})

	// API v1 路由组
	v1 := router.Group("/v1")
	{
		// 认证路由
		auth := v1.Group("/auth")
		{
			auth.POST("/send-code", sendCodeHandler)
			auth.POST("/login", loginHandler)
		}

		// 用户路由 (需要认证)
		users := v1.Group("/users", authMiddleware())
		{
			users.GET("/me", getUserHandler)
			users.PATCH("/me", updateUserHandler)
		}

		// 会话路由
		conversations := v1.Group("/conversations", authMiddleware())
		{
			conversations.GET("", listConversationsHandler)
			conversations.GET("/:id", getConversationHandler)
			conversations.POST("/:id/messages", sendMessageHandler)
			conversations.POST("/:id/hosting", updateHostingHandler)
			conversations.GET("/:id/briefing", getBriefingHandler)
		}

		// 分身路由
		agents := v1.Group("/agents", authMiddleware())
		{
			agents.GET("", listAgentsHandler)
			agents.POST("", createAgentHandler)
			agents.GET("/:id", getAgentHandler)
			agents.PATCH("/:id", updateAgentHandler)
			agents.DELETE("/:id", deleteAgentHandler)
			agents.PUT("/:id/hosting-rules", updateHostingRulesHandler)
		}

		// 供应商路由
		providers := v1.Group("/providers", authMiddleware())
		{
			providers.GET("", listProvidersHandler)
			providers.POST("/:id/keys", createKeyHandler)
			providers.DELETE("/:id/keys/:keyId", deleteKeyHandler)
		}

		// 轻友圈路由
		moments := v1.Group("/moments", authMiddleware())
		{
			moments.GET("", listMomentsHandler)
			moments.POST("", createMomentHandler)
			moments.GET("/drafts", listDraftsHandler)
		}

		// 用量路由
		v1.GET("/usage/summary", authMiddleware(), getUsageHandler)
	}

	// WebSocket 路由
	router.GET("/ws", wsHandler)

	// 获取端口
	port := viper.GetString("server.port")
	if port == "" {
		port = "8080"
	}

	// 启动服务器
	srv := &http.Server{
		Addr:    ":" + port,
		Handler: router,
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
	viper.AddConfigPath(".")
	viper.AddConfigPath("./configs")
	viper.AutomaticEnv()

	viper.SetDefault("server.port", "8080")
	viper.SetDefault("database.host", "localhost")
	viper.SetDefault("database.port", 5432)

	return viper.ReadInConfig()
}

func initLogger() (*zap.Logger, error) {
	env := viper.GetString("env")
	if env == "production" {
		return zap.NewProduction()
	}
	return zap.NewDevelopment()
}

// Handler 存根 (后续实现)
func sendCodeHandler(c *gin.Context)  { c.JSON(200, gin.H{"message": "send code"}) }
func loginHandler(c *gin.Context)     { c.JSON(200, gin.H{"token": "mock_token"}) }
func authMiddleware() gin.HandlerFunc { return func(c *gin.Context) { c.Next() } }
func getUserHandler(c *gin.Context)   { c.JSON(200, gin.H{"id": "u_1", "name": "澄"}) }
func updateUserHandler(c *gin.Context) {}
func listConversationsHandler(c *gin.Context) {
	c.JSON(200, []gin.H{{"id": "c_1", "name": "沈知遥"}})
}
func getConversationHandler(c *gin.Context) {}
func sendMessageHandler(c *gin.Context)     {}
func updateHostingHandler(c *gin.Context)   {}
func getBriefingHandler(c *gin.Context)     {}
func listAgentsHandler(c *gin.Context) {
	c.JSON(200, []gin.H{{"id": "ag_1", "name": "生活分身"}})
}
func createAgentHandler(c *gin.Context)  {}
func getAgentHandler(c *gin.Context)     {}
func updateAgentHandler(c *gin.Context)  {}
func deleteAgentHandler(c *gin.Context)  {}
func updateHostingRulesHandler(c *gin.Context) {}
func listProvidersHandler(c *gin.Context) {
	c.JSON(200, []gin.H{{"id": "p_1", "name": "OpenAI"}})
}
func createKeyHandler(c *gin.Context)    {}
func deleteKeyHandler(c *gin.Context)    {}
func listMomentsHandler(c *gin.Context)  {}
func createMomentHandler(c *gin.Context) {}
func listDraftsHandler(c *gin.Context)   {}
func getUsageHandler(c *gin.Context) {
	c.JSON(200, gin.H{"tokens": 12345, "cost": 1.23})
}
func wsHandler(c *gin.Context) {}
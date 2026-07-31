package handlers

import (
	"encoding/json"
	"log"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"aimessage/internal/auth"
	"aimessage/internal/users"
)

type AuthHandler struct {
	authService *auth.AuthService
}

func NewAuthHandler(authService *auth.AuthService) *AuthHandler {
	return &AuthHandler{authService: authService}
}

type SendCodeRequest struct {
	Phone   string `json:"phone" binding:"required"`
	Purpose string `json:"purpose" binding:"required,oneof=login register reset_password"`
}

type LoginRequest struct {
	Phone string `json:"phone" binding:"required"`
	Code  string `json:"code" binding:"required,len=6"`
}

type RefreshRequest struct {
	RefreshToken string `json:"refresh_token" binding:"required"`
}

type LoginResponse struct {
	AccessToken  string       `json:"access_token"`
	RefreshToken string       `json:"refresh_token"`
	ExpiresIn    int64        `json:"expires_in"`
	User         UserResponse `json:"user"`
}

type UserResponse struct {
	ID        string   `json:"id"`
	Phone     string   `json:"phone"`
	Nickname  string   `json:"nickname"`
	Avatar    string   `json:"avatar,omitempty"`
	Gender    string   `json:"gender,omitempty"`
	Birthday  string   `json:"birthday,omitempty"`
	Bio       string   `json:"bio,omitempty"`
	Interests []string `json:"interests,omitempty"`
}

// SendCode 发送验证码
func (h *AuthHandler) SendCode(c *gin.Context) {
	var req SendCodeRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// 生成验证码
	code, err := auth.GenerateVerificationCode()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to generate code"})
		return
	}

	// 保存验证码 (5分钟有效)
	ctx := c.Request.Context()
	err = users.CreateVerificationCode(ctx, req.Phone, code, req.Purpose, 5*time.Minute)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to save code"})
		return
	}

	// TODO: 实际发送短信
	// development mode: 返回验证码供测试
	c.JSON(http.StatusOK, gin.H{
		"message":  "code sent",
		"dev_code": code, // 生产环境删除此字段
	})
}

// Login 登录
func (h *AuthHandler) Login(c *gin.Context) {
	var req LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	ctx := c.Request.Context()

	// 验证验证码
	valid, err := users.VerifyCode(ctx, req.Phone, req.Code, "login")
	if err != nil || !valid {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid code"})
		return
	}

	// 查找或创建用户
	user, err := users.GetUserByPhone(ctx, req.Phone)
	if err != nil {
		// 用户不存在，自动注册
		user, err = users.CreateUser(ctx, req.Phone, "用户"+req.Phone[len(req.Phone)-4:])
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to create user"})
			return
		}
	}

	// 生成 tokens
	tokens, err := h.authService.GenerateTokenPair(user.ID.String(), user.Phone)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to generate token"})
		return
	}

	c.JSON(http.StatusOK, LoginResponse{
		AccessToken:  tokens.AccessToken,
		RefreshToken: tokens.RefreshToken,
		ExpiresIn:    tokens.ExpiresIn,
		User: UserResponse{
			ID:       user.ID.String(),
			Phone:    user.Phone,
			Nickname: user.Nickname,
			Avatar:   stringValue(user.Avatar),
		},
	})
}

// Refresh 刷新 token
func (h *AuthHandler) Refresh(c *gin.Context) {
	var req RefreshRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// TODO: 验证 refresh token 并生成新的 access token
	c.JSON(http.StatusOK, gin.H{
		"access_token": "new_access_token",
		"expires_in":   900,
	})
}

// GetMe 获取当前用户信息
func (h *AuthHandler) GetMe(c *gin.Context) {
	userID := auth.GetUserID(c)
	log.Printf("[GetMe] userID from token: %s", userID)
	
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	ctx := c.Request.Context()
	uid, err := uuid.Parse(userID)
	if err != nil {
		log.Printf("[GetMe] invalid UUID: %v", err)
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user id"})
		return
	}
	
	user, err := users.GetUserByID(ctx, uid)
	if err != nil {
		log.Printf("[GetMe] user not found: %v", err)
		c.JSON(http.StatusNotFound, gin.H{"error": "user not found"})
		return
	}

	// 获取interests
	var interests []string
	if user.Interests != nil {
		json.Unmarshal([]byte(*user.Interests), &interests)
	}

	c.JSON(http.StatusOK, UserResponse{
		ID:        user.ID.String(),
		Phone:     user.Phone,
		Nickname:  user.Nickname,
		Avatar:    stringValue(user.Avatar),
		Gender:    stringValue(user.Gender),
		Birthday:  stringValue(user.Birthday),
		Bio:       stringValue(user.Bio),
		Interests: interests,
	})
}

// UpdateMe 更新用户信息
func (h *AuthHandler) UpdateMe(c *gin.Context) {
	userID := auth.GetUserID(c)
	if userID == "" {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
		return
	}

	var updates struct {
		Nickname  string `json:"nickname,omitempty"`
		Avatar    string `json:"avatar,omitempty"`
		Gender    string `json:"gender,omitempty"`
		Birthday  string `json:"birthday,omitempty"`
		Bio       string `json:"bio,omitempty"`
		Interests string `json:"interests,omitempty"` // JSON array string
	}

	if err := c.ShouldBindJSON(&updates); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// 调试日志
	c.Writer.Header().Set("X-Debug-UserID", userID)
	c.Writer.Header().Set("X-Debug-Nickname", updates.Nickname)

	ctx := c.Request.Context()
	uid, _ := uuid.Parse(userID)
	
	// 更新用户信息
	err := users.UpdateUserProfile(ctx, uid, updates.Nickname, updates.Avatar, updates.Gender, updates.Birthday, updates.Bio, updates.Interests)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to update user", "detail": err.Error()})
		return
	}

	// 返回成功响应
	c.JSON(http.StatusOK, gin.H{"message": "updated", "nickname": updates.Nickname})
}

// Logout 登出
func (h *AuthHandler) Logout(c *gin.Context) {
	// TODO: 清除 session
	c.JSON(http.StatusOK, gin.H{"message": "logged out"})
}

func stringValue(s *string) string {
	if s == nil {
		return ""
	}
	return *s
}

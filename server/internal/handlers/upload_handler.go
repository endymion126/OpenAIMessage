package handlers

import (
	"context"
	"fmt"
	"mime/multipart"
	"net/http"
	"path/filepath"
	"strings"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/spf13/viper"
	"go.uber.org/zap"

	"aimessage/internal/storage"
)

// UploadHandler 文件上传处理器
type UploadHandler struct {
	storage storage.Storage
	logger  *zap.Logger
}

// NewUploadHandler 创建上传处理器
func NewUploadHandler(storage storage.Storage, logger *zap.Logger) *UploadHandler {
	return &UploadHandler{
		storage: storage,
		logger:  logger,
	}
}

// UploadRequest 上传请求
type UploadRequest struct {
	File           *multipart.FileHeader `form:"file" binding:"required"`
	Type           string                `form:"type" binding:"required"` // image, video, audio, file
	ConversationID string                `form:"conversation_id"`
}

// UploadResponse 上传响应
type UploadResponse struct {
	URL       string                 `json:"url"`
	Thumbnail string                 `json:"thumbnail,omitempty"`
	Metadata  map[string]interface{} `json:"metadata,omitempty"`
}

// Upload 上传文件
func (h *UploadHandler) Upload(c *gin.Context) {
	// 解析请求
	var req UploadRequest
	if err := c.ShouldBind(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// 打开文件
	file, err := req.File.Open()
	if err != nil {
		h.logger.Error("Failed to open file", zap.Error(err))
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to open file"})
		return
	}
	defer file.Close()

	// 验证文件类型
	contentType := req.File.Header.Get("Content-Type")
	if !isValidFileType(contentType, req.Type) {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid file type"})
		return
	}

	// 验证文件大小
	if req.File.Size > getMaxFileSize(req.Type) {
		c.JSON(http.StatusBadRequest, gin.H{"error": "file too large"})
		return
	}

	// 生成文件 key
	key := generateFileKey(req.File.Filename, contentType, req.Type)

	// 上传文件
	var fileURL, thumbURL string
	var metadata map[string]interface{}
	
	if req.Type == "video" {
		// 视频：使用带元数据的上传方法
		fileURL, thumbURL, metadata, err = h.storage.UploadVideoWithMetadata(
			context.Background(),
			key,
			file,
			req.File.Size,
			contentType,
		)
	} else if req.Type == "image" {
		fileURL, thumbURL, err = h.storage.UploadWithThumbnail(
			context.Background(),
			key,
			file,
			req.File.Size,
			contentType,
		)
	} else {
		fileURL, err = h.storage.Upload(
			context.Background(),
			key,
			file,
			req.File.Size,
			contentType,
		)
	}

	if err != nil {
		h.logger.Error("Failed to upload file", zap.Error(err))
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to upload file"})
		return
	}

	// 构建响应
	response := UploadResponse{
		URL:       fileURL,
		Thumbnail: thumbURL,
	}

	// 合并元数据
	if metadata == nil {
		metadata = map[string]interface{}{}
	}
	metadata["size"] = req.File.Size
	metadata["format"] = getFormat(contentType)
	response.Metadata = metadata

	h.logger.Info("File uploaded successfully",
		zap.String("key", key),
		zap.String("url", fileURL),
		zap.String("type", req.Type),
	)

	c.JSON(http.StatusOK, response)
}

// generateFileKey 生成文件存储 key
func generateFileKey(filename, contentType, fileType string) string {
	ext := filepath.Ext(filename)
	if ext == "" {
		ext = getExtFromContentType(contentType)
	}

	// 按类型和日期组织文件
	dateDir := strings.ReplaceAll(strings.Split(uuid.New().String(), "-")[0], "-", "")[:6]
	return fmt.Sprintf("%s/%s/%s%s", fileType, dateDir, uuid.New().String(), ext)
}

// isValidFileType 验证文件类型
func isValidFileType(contentType, fileType string) bool {
	validTypes := map[string][]string{
		"image": {"image/jpeg", "image/png", "image/gif", "image/webp"},
		"video": {"video/mp4", "video/webm", "video/quicktime"},
		"audio": {"audio/mpeg", "audio/mp4", "audio/ogg", "audio/wav"},
		"file":  {"application/pdf", "application/msword", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"},
	}

	allowed, ok := validTypes[fileType]
	if !ok {
		return false
	}

	for _, t := range allowed {
		if strings.HasPrefix(contentType, t) {
			return true
		}
	}

	return false
}

// getMaxFileSize 获取最大文件大小（字节）
func getMaxFileSize(fileType string) int64 {
	maxSizes := map[string]int64{
		"image": 10 * 1024 * 1024,   // 10MB
		"video": 50 * 1024 * 1024,   // 50MB
		"audio": 10 * 1024 * 1024,   // 10MB
		"file":  20 * 1024 * 1024,   // 20MB
	}

	if size, ok := maxSizes[fileType]; ok {
		return size
	}
	return 10 * 1024 * 1024 // 默认 10MB
}

// getExtFromContentType 根据 Content-Type 获取扩展名
func getExtFromContentType(contentType string) string {
	types := map[string]string{
		"image/jpeg":    ".jpg",
		"image/png":     ".png",
		"image/gif":     ".gif",
		"image/webp":    ".webp",
		"video/mp4":     ".mp4",
		"video/webm":    ".webm",
		"audio/mpeg":    ".mp3",
		"audio/mp4":     ".m4a",
		"audio/ogg":     ".ogg",
		"application/pdf": ".pdf",
	}

	if ext, ok := types[contentType]; ok {
		return ext
	}
	return ""
}

// getFormat 获取文件格式
func getFormat(contentType string) string {
	parts := strings.Split(contentType, "/")
	if len(parts) == 2 {
		return parts[1]
	}
	return ""
}

// SetupStorage 设置存储服务
func SetupStorage() (storage.Storage, error) {
	storageType := viper.GetString("storage.type")

	switch storageType {
	case "local":
		dir := viper.GetString("storage.local.dir")
		urlPrefix := viper.GetString("storage.local.url_prefix")
		return storage.NewLocalStorage(dir, urlPrefix)

	case "oss":
		endpoint := viper.GetString("storage.oss.endpoint")
		bucket := viper.GetString("storage.oss.bucket")
		accessKeyID := viper.GetString("storage.oss.access_key_id")
		accessKeySecret := viper.GetString("storage.oss.access_key_secret")
		cdnDomain := viper.GetString("storage.oss.cdn_domain")
		useHTTPS := viper.GetBool("storage.oss.use_https")

		return storage.NewOSSStorage(endpoint, bucket, accessKeyID, accessKeySecret, cdnDomain, useHTTPS)

	default:
		return nil, fmt.Errorf("unsupported storage type: %s", storageType)
	}
}
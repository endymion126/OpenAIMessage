package storage

import (
	"bytes"
	"context"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"

	"github.com/google/uuid"
	"go.uber.org/zap"

	"aimessage/internal/video"
)

// LocalStorage 本地存储
type LocalStorage struct {
	dir       string // 存储目录
	urlPrefix string // URL 前缀
}

// NewLocalStorage 创建本地存储
func NewLocalStorage(dir, urlPrefix string) (*LocalStorage, error) {
	// 确保目录存在
	if err := os.MkdirAll(dir, 0755); err != nil {
		return nil, fmt.Errorf("failed to create directory: %w", err)
	}

	return &LocalStorage{
		dir:       dir,
		urlPrefix: urlPrefix,
	}, nil
}

// Upload 上传文件
func (s *LocalStorage) Upload(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, error) {
	// 生成文件路径
	filePath := filepath.Join(s.dir, key)
	
	// 确保目录存在
	dir := filepath.Dir(filePath)
	if err := os.MkdirAll(dir, 0755); err != nil {
		return "", fmt.Errorf("failed to create directory: %w", err)
	}

	// 创建文件
	file, err := os.Create(filePath)
	if err != nil {
		return "", fmt.Errorf("failed to create file: %w", err)
	}
	defer file.Close()

	// 写入文件
	if _, err := io.Copy(file, reader); err != nil {
		return "", fmt.Errorf("failed to write file: %w", err)
	}

	// 返回 URL
	return s.GetURL(key), nil
}

// UploadWithThumbnail 上传文件并生成缩略图
func (s *LocalStorage) UploadWithThumbnail(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, string, error) {
	// 图片：暂不支持缩略图，直接上传
	if strings.HasPrefix(contentType, "image/") {
		url, err := s.Upload(ctx, key, reader, size, contentType)
		return url, "", err
	}

	// 视频：使用 FFmpeg 生成缩略图
	if strings.HasPrefix(contentType, "video/") {
		return s.uploadVideoWithThumbnail(ctx, key, reader, size, contentType)
	}

	// 其他类型：直接上传
	url, err := s.Upload(ctx, key, reader, size, contentType)
	return url, "", err
}

// uploadVideoWithThumbnail 上传视频并生成缩略图
func (s *LocalStorage) uploadVideoWithThumbnail(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, string, error) {
	// 检查 FFmpeg 是否可用
	if err := video.CheckFFmpeg(); err != nil {
		zap.L().Warn("ffmpeg not available, uploading video without thumbnail", zap.Error(err))
		url, err := s.Upload(ctx, key, reader, size, contentType)
		return url, "", err
	}

	// 将视频保存到临时文件
	tmpFile, err := os.CreateTemp("", "video-*.mp4")
	if err != nil {
		return "", "", fmt.Errorf("failed to create temp file: %w", err)
	}
	tmpPath := tmpFile.Name()
	defer os.Remove(tmpPath)

	// 写入视频数据
	if _, err := io.Copy(tmpFile, reader); err != nil {
		tmpFile.Close()
		return "", "", fmt.Errorf("failed to write temp file: %w", err)
	}
	tmpFile.Close() // 关闭文件，确保数据写入磁盘

	// 生成缩略图
	thumbWidth := 360 // 提高清晰度
	thumbData, _, err := video.GenerateThumbnail(tmpPath, thumbWidth)
	if err != nil {
		zap.L().Warn("failed to generate thumbnail, uploading video without it", zap.Error(err))
	}

	// 重新打开文件上传原视频
	videoFile, err := os.Open(tmpPath)
	if err != nil {
		return "", "", fmt.Errorf("failed to open video file: %w", err)
	}
	defer videoFile.Close()

	// 上传原视频
	videoURL, err := s.Upload(ctx, key, videoFile, size, contentType)
	if err != nil {
		return "", "", fmt.Errorf("failed to upload video: %w", err)
	}

	// 如果缩略图生成失败，直接返回
	if thumbData == nil {
		return videoURL, "", nil
	}

	// 生成缩略图 key
	ext := filepath.Ext(key)
	thumbKey := strings.Replace(key, ext, "_thumb.jpg", 1)
	// 将缩略图保存到 thumb/ 目录
	thumbKey = strings.Replace(thumbKey, "video/", "thumb/", 1)

	// 上传缩略图
	thumbURL, err := s.Upload(ctx, thumbKey, bytes.NewReader(thumbData), int64(len(thumbData)), "image/jpeg")
	if err != nil {
		zap.L().Warn("failed to upload thumbnail", zap.Error(err))
		return videoURL, "", nil
	}

	return videoURL, thumbURL, nil
}

// UploadVideoWithMetadata 上传视频并生成缩略图，返回视频元数据
func (s *LocalStorage) UploadVideoWithMetadata(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, string, map[string]interface{}, error) {
	// 检查 FFmpeg 是否可用
	if err := video.CheckFFmpeg(); err != nil {
		zap.L().Warn("ffmpeg not available, uploading video without thumbnail", zap.Error(err))
		url, err := s.Upload(ctx, key, reader, size, contentType)
		return url, "", nil, err
	}

	// 将视频保存到临时文件
	tmpFile, err := os.CreateTemp("", "video-*.mp4")
	if err != nil {
		return "", "", nil, fmt.Errorf("failed to create temp file: %w", err)
	}
	tmpPath := tmpFile.Name()
	defer os.Remove(tmpPath)

	// 写入视频数据
	if _, err := io.Copy(tmpFile, reader); err != nil {
		tmpFile.Close()
		return "", "", nil, fmt.Errorf("failed to write temp file: %w", err)
	}
	tmpFile.Close() // 关闭文件，确保数据写入磁盘

	// 生成缩略图并获取视频信息
	thumbWidth := 360 // 提高清晰度
	thumbData, videoInfo, err := video.GenerateThumbnail(tmpPath, thumbWidth)
	if err != nil {
		zap.L().Warn("failed to generate thumbnail", zap.Error(err))
	}

	// 重新打开文件上传原视频
	videoFile, err := os.Open(tmpPath)
	if err != nil {
		return "", "", nil, fmt.Errorf("failed to open video file: %w", err)
	}
	defer videoFile.Close()

	// 上传原视频
	videoURL, err := s.Upload(ctx, key, videoFile, size, contentType)
	if err != nil {
		return "", "", nil, fmt.Errorf("failed to upload video: %w", err)
	}

	// 构建元数据
	metadata := map[string]interface{}{
		"duration": 0,
		"width":    0,
		"height":   0,
	}
	if videoInfo != nil {
		metadata = map[string]interface{}{
			"duration": videoInfo.Duration,
			"width":    videoInfo.Width,
			"height":   videoInfo.Height,
		}
	}

	// 如果缩略图生成失败，直接返回
	if thumbData == nil {
		return videoURL, "", metadata, nil
	}

	// 生成缩略图 key
	ext := filepath.Ext(key)
	thumbKey := strings.Replace(key, ext, "_thumb.jpg", 1)
	// 将缩略图保存到 thumb/ 目录
	thumbKey = strings.Replace(thumbKey, "video/", "thumb/", 1)

	// 上传缩略图
	thumbURL, err := s.Upload(ctx, thumbKey, bytes.NewReader(thumbData), int64(len(thumbData)), "image/jpeg")
	if err != nil {
		zap.L().Warn("failed to upload thumbnail", zap.Error(err))
	}

	return videoURL, thumbURL, metadata, nil
}

// Delete 删除文件
func (s *LocalStorage) Delete(ctx context.Context, key string) error {
	filePath := filepath.Join(s.dir, key)
	return os.Remove(filePath)
}

// GetURL 获取文件 URL
func (s *LocalStorage) GetURL(key string) string {
	return fmt.Sprintf("%s/%s", s.urlPrefix, key)
}

// GetThumbnailURL 获取缩略图 URL
func (s *LocalStorage) GetThumbnailURL(key string) string {
	// 本地存储暂不支持缩略图
	return ""
}

// GenerateKey 生成文件 key
func GenerateKey(filename string, contentType string) string {
	ext := filepath.Ext(filename)
	if ext == "" {
		// 根据内容类型推断扩展名
		ext = getExtFromContentType(contentType)
	}
	
	// 按日期组织文件
	dateDir := strings.ReplaceAll(strings.Split(uuid.New().String(), "-")[0], "-", "")[:6]
	return fmt.Sprintf("%s/%s%s", dateDir, uuid.New().String(), ext)
}

// getExtFromContentType 根据 Content-Type 获取扩展名
func getExtFromContentType(contentType string) string {
	switch contentType {
	case "image/jpeg":
		return ".jpg"
	case "image/png":
		return ".png"
	case "image/gif":
		return ".gif"
	case "image/webp":
		return ".webp"
	case "video/mp4":
		return ".mp4"
	case "video/webm":
		return ".webm"
	case "audio/mpeg":
		return ".mp3"
	case "audio/mp4":
		return ".m4a"
	case "audio/ogg":
		return ".ogg"
	case "application/pdf":
		return ".pdf"
	default:
		return ""
	}
}
package storage

import (
	"context"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"

	"github.com/google/uuid"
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
	// 本地存储暂不支持缩略图，后续可以添加
	url, err := s.Upload(ctx, key, reader, size, contentType)
	return url, "", err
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
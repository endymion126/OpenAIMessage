package storage

import (
	"context"
	"fmt"
	"io"
	"path/filepath"
	"strings"

	"github.com/google/uuid"
)

// OSSStorage 阿里云 OSS 存储（待实现）
// 需要添加依赖：go get github.com/aliyun/aliyun-oss-go-sdk/oss
type OSSStorage struct {
	endpoint string
	bucketName string
	cdnDomain  string
	useHTTPS   bool
}

// NewOSSStorage 创建 OSS 存储
func NewOSSStorage(endpoint, bucketName, accessKeyID, accessKeySecret string, cdnDomain string, useHTTPS bool) (*OSSStorage, error) {
	// TODO: 添加 OSS SDK 依赖后实现
	return &OSSStorage{
		endpoint:   endpoint,
		bucketName: bucketName,
		cdnDomain:  cdnDomain,
		useHTTPS:   useHTTPS,
	}, nil
}

// Upload 上传文件（待实现）
func (s *OSSStorage) Upload(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, error) {
	// TODO: 实现 OSS 上传
	return "", fmt.Errorf("OSS storage not implemented yet")
}

// UploadWithThumbnail 上传文件并生成缩略图（待实现）
func (s *OSSStorage) UploadWithThumbnail(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, string, error) {
	// TODO: 实现 OSS 上传
	return "", "", fmt.Errorf("OSS storage not implemented yet")
}

// UploadVideoWithMetadata 上传视频并生成缩略图，返回视频元数据（待实现）
func (s *OSSStorage) UploadVideoWithMetadata(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, string, map[string]interface{}, error) {
	// TODO: 实现 OSS 上传
	return "", "", nil, fmt.Errorf("OSS storage not implemented yet")
}

// Delete 删除文件（待实现）
func (s *OSSStorage) Delete(ctx context.Context, key string) error {
	// TODO: 实现 OSS 删除
	return fmt.Errorf("OSS storage not implemented yet")
}

// GetURL 获取文件 URL
func (s *OSSStorage) GetURL(key string) string {
	// 使用 CDN 域名（如果配置）
	domain := s.cdnDomain
	if domain == "" {
		domain = fmt.Sprintf("%s.%s", s.bucketName, s.endpoint)
	}

	scheme := "http"
	if s.useHTTPS {
		scheme = "https"
	}

	return fmt.Sprintf("%s://%s/%s", scheme, domain, key)
}

// GetThumbnailURL 获取缩略图 URL
func (s *OSSStorage) GetThumbnailURL(key string) string {
	// OSS 图片处理样式（需要预先配置）
	// 例如：?x-oss-process=image/resize,w_200
	return s.GetURL(key) + "?x-oss-process=image/resize,w_200"
}

// GenerateOSSKey 生成 OSS 文件 key
func GenerateOSSKey(filename string, contentType string) string {
	ext := filepath.Ext(filename)
	if ext == "" {
		ext = getExtFromContentType(contentType)
	}
	
	// 按日期组织文件
	dateDir := strings.ReplaceAll(strings.Split(uuid.New().String(), "-")[0], "-", "")[:6]
	return fmt.Sprintf("%s/%s%s", dateDir, uuid.New().String(), ext)
}

// GetSignedURL 获取带签名的临时 URL（用于私有文件）
func (s *OSSStorage) GetSignedURL(key string, expiredInSeconds int64) (string, error) {
	// TODO: 实现 OSS 签名 URL
	return "", fmt.Errorf("OSS signed URL not implemented yet")
}
package storage

import (
	"context"
	"io"
)

// Storage 存储接口
type Storage interface {
	// Upload 上传文件
	Upload(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (string, error)
	
	// UploadWithThumbnail 上传文件并生成缩略图（图片/视频）
	UploadWithThumbnail(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (fileURL, thumbURL string, err error)
	
	// UploadVideoWithMetadata 上传视频并生成缩略图，返回视频元数据
	UploadVideoWithMetadata(ctx context.Context, key string, reader io.Reader, size int64, contentType string) (fileURL, thumbURL string, metadata map[string]interface{}, err error)
	
	// Delete 删除文件
	Delete(ctx context.Context, key string) error
	
	// GetURL 获取文件 URL
	GetURL(key string) string
	
	// GetThumbnailURL 获取缩略图 URL
	GetThumbnailURL(key string) string
}

// FileInfo 文件信息
type FileInfo struct {
	URL         string            `json:"url"`
	Thumbnail   string            `json:"thumbnail,omitempty"`
	ContentType string            `json:"content_type"`
	Size        int64             `json:"size"`
	Metadata    map[string]interface{} `json:"metadata,omitempty"`
}
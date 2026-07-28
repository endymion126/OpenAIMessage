package config

import (
	"os"
	"path/filepath"

	"gopkg.in/yaml.v3"
)

// Config 应用配置
type Config struct {
	Storage StorageConfig `yaml:"storage"`
}

// StorageConfig 存储配置
type StorageConfig struct {
	Type  string      `yaml:"type"`  // local 或 oss
	Local LocalConfig `yaml:"local"` // 本地存储配置
	OSS   OSSConfig   `yaml:"oss"`   // 阿里云 OSS 配置
}

// LocalConfig 本地存储配置
type LocalConfig struct {
	Dir       string `yaml:"dir"`        // 存储目录
	URLPrefix string `yaml:"url_prefix"` // URL 前缀
}

// OSSConfig 阿里云 OSS 配置
type OSSConfig struct {
	Endpoint        string `yaml:"endpoint"`         // OSS Endpoint
	Bucket          string `yaml:"bucket"`           // Bucket 名称
	AccessKeyID     string `yaml:"access_key_id"`    // AccessKey ID
	AccessKeySecret string `yaml:"access_key_secret"` // AccessKey Secret
	CDNDomain       string `yaml:"cdn_domain"`       // CDN 加速域名（可选）
	UseHTTPS        bool   `yaml:"use_https"`        // 是否使用 HTTPS
}

// LoadConfig 加载配置
func LoadConfig(path string) (*Config, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}

	var config Config
	if err := yaml.Unmarshal(data, &config); err != nil {
		return nil, err
	}

	// 创建本地存储目录
	if config.Storage.Type == "local" {
		absPath, err := filepath.Abs(config.Storage.Local.Dir)
		if err != nil {
			return nil, err
		}
		config.Storage.Local.Dir = absPath

		if err := os.MkdirAll(absPath, 0755); err != nil {
			return nil, err
		}
	}

	return &config, nil
}
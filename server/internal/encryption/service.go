package encryption

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"errors"
	"io"
)

var (
	ErrInvalidKey        = errors.New("invalid encryption key")
	ErrInvalidCiphertext = errors.New("invalid ciphertext")
	ErrDecryptionFailed  = errors.New("decryption failed")
)

// Service 消息加密服务
type Service struct {
	key []byte
	gcm cipher.AEAD
}

// NewService 创建加密服务
func NewService(key string) (*Service, error) {
	// 密钥必须是 16, 24, 或 32 字节
	keyBytes := []byte(key)
	if len(keyBytes) != 16 && len(keyBytes) != 24 && len(keyBytes) != 32 {
		return nil, ErrInvalidKey
	}

	block, err := aes.NewCipher(keyBytes)
	if err != nil {
		return nil, err
	}

	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}

	return &Service{
		key: keyBytes,
		gcm: gcm,
	}, nil
}

// Encrypt 加密消息
func (s *Service) Encrypt(plaintext string) (string, error) {
	if plaintext == "" {
		return "", nil
	}

	plaintextBytes := []byte(plaintext)

	// 生成随机 nonce
	nonce := make([]byte, s.gcm.NonceSize())
	if _, err := io.ReadFull(rand.Reader, nonce); err != nil {
		return "", err
	}

	// 加密
	ciphertext := s.gcm.Seal(nonce, nonce, plaintextBytes, nil)

	// Base64 编码
	return base64.StdEncoding.EncodeToString(ciphertext), nil
}

// Decrypt 解密消息
func (s *Service) Decrypt(ciphertext string) (string, error) {
	if ciphertext == "" {
		return "", nil
	}

	// Base64 解码
	ciphertextBytes, err := base64.StdEncoding.DecodeString(ciphertext)
	if err != nil {
		return "", ErrInvalidCiphertext
	}

	// 检查长度
	if len(ciphertextBytes) < s.gcm.NonceSize() {
		return "", ErrInvalidCiphertext
	}

	// 提取 nonce
	nonce := ciphertextBytes[:s.gcm.NonceSize()]
	ciphertextBytes = ciphertextBytes[s.gcm.NonceSize():]

	// 解密
	plaintextBytes, err := s.gcm.Open(nil, nonce, ciphertextBytes, nil)
	if err != nil {
		return "", ErrDecryptionFailed
	}

	return string(plaintextBytes), nil
}

// EncryptMessage 加密 WebSocket 消息
func (s *Service) EncryptMessage(messageType string, data string) (string, error) {
	// 消息格式: type:data
	payload := messageType + ":" + data
	return s.Encrypt(payload)
}

// DecryptMessage 解密 WebSocket 消息
func (s *Service) DecryptMessage(encrypted string) (string, string, error) {
	decrypted, err := s.Decrypt(encrypted)
	if err != nil {
		return "", "", err
	}

	// 解析消息格式
	var msgType, data string
	for i, c := range decrypted {
		if c == ':' {
			msgType = decrypted[:i]
			data = decrypted[i+1:]
			break
		}
	}

	if msgType == "" {
		return "", "", ErrInvalidCiphertext
	}

	return msgType, data, nil
}

// GenerateKey 生成随机密钥
func GenerateKey(length int) (string, error) {
	if length != 16 && length != 24 && length != 32 {
		length = 32 // 默认 256 位
	}

	key := make([]byte, length)
	if _, err := io.ReadFull(rand.Reader, key); err != nil {
		return "", err
	}

	return base64.StdEncoding.EncodeToString(key), nil
}
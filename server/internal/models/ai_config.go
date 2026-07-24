package models

// UpdateAIConfigRequest 更新AI配置请求
type UpdateAIConfigRequest struct {
	BaseURL      string `json:"base_url"`
	ChatModel    string `json:"chat_model"`
	VisionModel  string `json:"vision_model"`
	SummaryModel string `json:"summary_model"`
}
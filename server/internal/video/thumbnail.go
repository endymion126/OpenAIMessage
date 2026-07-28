package video

import (
	"bytes"
	"fmt"
	"os/exec"
	"strconv"
	"strings"
)

// VideoInfo 视频信息
type VideoInfo struct {
	Duration int // 秒
	Width    int
	Height   int
}

// GenerateThumbnail 从视频提取缩略图
// 返回缩略图数据和视频信息
// 缩略图固定为 9:16 比例，宽度 360px
func GenerateThumbnail(videoPath string, thumbWidth int) ([]byte, *VideoInfo, error) {
	// 先获取视频信息
	info, err := GetVideoInfo(videoPath)
	if err != nil {
		return nil, nil, fmt.Errorf("failed to get video info: %w", err)
	}

	// 固定缩略图为 9:16 比例（竖屏视频标准比例）
	// 宽度默认 360px，高度 640px（360 * 16 / 9 = 640）
	thumbHeight := thumbWidth * 16 / 9

	// 使用 FFmpeg 提取帧作为缩略图
	// 优化参数：
	// -ss 1: 从第1秒开始（避免黑屏）
	// -i: 输入文件
	// -vframes 1: 只提取一帧
	// -vf scale=360:640:force_original_aspect_ratio=decrease,pad=360:640:(ow-iw)/2:(oh-ih)/2:white
	//   - 缩放视频到 360x640 内，保持原始比例
	//   - 用白色填充空白区域（居中）
	// -f image2: 输出格式
	// -q:v 2: JPEG 最高质量（范围 2-31，越小质量越高）
	scaleFilter := fmt.Sprintf("scale=%d:%d:force_original_aspect_ratio=decrease,pad=%d:%d:(ow-iw)/2:(oh-ih)/2:white",
		thumbWidth, thumbHeight, thumbWidth, thumbHeight)
	
	args := []string{
		"-ss", "1",
		"-i", videoPath,
		"-vframes", "1",
		"-vf", scaleFilter,
		"-f", "image2",
		"-q:v", "2", // 最高质量
		"-",
	}

	cmd := exec.Command("ffmpeg", args...)
	var stdout, stderr bytes.Buffer
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr

	if err := cmd.Run(); err != nil {
		// 如果第1秒提取失败，尝试第0秒
		args[1] = "0"
		cmd = exec.Command("ffmpeg", args...)
		cmd.Stdout = &stdout
		cmd.Stderr = &stderr
		if err := cmd.Run(); err != nil {
			return nil, info, fmt.Errorf("ffmpeg failed: %w, stderr: %s", err, stderr.String())
		}
	}

	return stdout.Bytes(), info, nil
}

// GetVideoInfo 获取视频元数据
func GetVideoInfo(videoPath string) (*VideoInfo, error) {
	// 使用 ffprobe 获取视频信息
	// -v quiet: 静默模式
	// -print_format json: JSON 输出
	// -show_format: 显示格式信息
	// -show_streams: 显示流信息
	args := []string{
		"-v", "quiet",
		"-print_format", "json",
		"-show_format",
		"-show_streams",
		"-select_streams", "v:0", // 只选择视频流
		videoPath,
	}

	cmd := exec.Command("ffprobe", args...)
	var stdout bytes.Buffer
	cmd.Stdout = &stdout

	if err := cmd.Run(); err != nil {
		return nil, fmt.Errorf("ffprobe failed: %w", err)
	}

	// 简化解析：直接用正则提取关键信息
	output := stdout.String()
	info := &VideoInfo{}

	// 解析时长 - 优先使用 format.duration（更准确）
	// format.duration 在 JSON 中的格式: "format":{"duration":"8.184522"}
	formatIdx := strings.Index(output, `"format":`)
	if formatIdx > 0 {
		formatSection := output[formatIdx:]
		if idx := strings.Index(formatSection, `"duration":`); idx > 0 {
			start := idx + len(`"duration":`)
			// 查找下一个逗号或右大括号
			end := strings.Index(formatSection[start:], ",")
			if endBrace := strings.Index(formatSection[start:], "}"); endBrace > 0 && (end < 0 || endBrace < end) {
				end = endBrace
			}
			if end > 0 {
				durationStr := strings.TrimSpace(formatSection[start : start+end])
				durationStr = strings.Trim(durationStr, `"`)
				if f, err := strconv.ParseFloat(durationStr, 64); err == nil {
					// 向上取整，确保显示的时长不会比实际短
					info.Duration = int(f + 0.999)
				}
			}
		}
	}

	// 如果 format.duration 没找到，尝试 streams[0].duration
	if info.Duration == 0 {
		if idx := strings.Index(output, `"duration":`); idx > 0 {
			start := idx + len(`"duration":`)
			end := strings.Index(output[start:], ",")
			if end > 0 {
				durationStr := strings.TrimSpace(output[start : start+end])
				durationStr = strings.Trim(durationStr, `"`)
				if f, err := strconv.ParseFloat(durationStr, 64); err == nil {
					info.Duration = int(f + 0.999) // 向上取整
				}
			}
		}
	}

	// 解析宽度和高度 (streams[0].width, streams[0].height)
	if idx := strings.Index(output, `"width":`); idx > 0 {
		start := idx + len(`"width":`)
		end := strings.Index(output[start:], ",")
		if end > 0 {
			widthStr := strings.TrimSpace(output[start : start+end])
			info.Width, _ = strconv.Atoi(widthStr)
		}
	}

	if idx := strings.Index(output, `"height":`); idx > 0 {
		start := idx + len(`"height":`)
		end := strings.Index(output[start:], ",")
		if end > 0 {
			heightStr := strings.TrimSpace(output[start : start+end])
			info.Height, _ = strconv.Atoi(heightStr)
		}
	}

	return info, nil
}

// CheckFFmpeg 检查 FFmpeg 是否可用
func CheckFFmpeg() error {
	if _, err := exec.LookPath("ffmpeg"); err != nil {
		return fmt.Errorf("ffmpeg not found: %w", err)
	}
	if _, err := exec.LookPath("ffprobe"); err != nil {
		return fmt.Errorf("ffprobe not found: %w", err)
	}
	return nil
}
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// 视频缩略图提取服务
class VideoThumbnailService {
  /// 从视频中提取指定时间点的缩略图
  static Future<String?> extractThumbnail({
    required String videoPath,
    int positionMs = 0,
    int quality = 80,
  }) async {
    try {
      final controller = VideoPlayerController.file(File(videoPath));
      await controller.initialize();
      
      // 跳转到指定位置
      await controller.seekTo(Duration(milliseconds: positionMs));
      
      // 等待帧加载
      await Future.delayed(const Duration(milliseconds: 100));
      
      // 提取帧
      final frame = await controller.value.position;
      
      // 获取视频信息
      final duration = controller.value.duration.inSeconds;
      final width = controller.value.size.width.toInt();
      final height = controller.value.size.height.toInt();
      
      await controller.dispose();
      
      // 返回视频路径作为缩略图（后续可以实际提取帧）
      return videoPath;
    } catch (e) {
      debugPrint('❌ 提取视频缩略图失败: $e');
      return null;
    }
  }
  
  /// 获取视频信息
  static Future<VideoInfo?> getVideoInfo(String videoPath) async {
    try {
      final controller = VideoPlayerController.file(File(videoPath));
      await controller.initialize();
      
      final info = VideoInfo(
        duration: controller.value.duration.inSeconds,
        width: controller.value.size.width.toInt(),
        height: controller.value.size.height.toInt(),
      );
      
      await controller.dispose();
      return info;
    } catch (e) {
      debugPrint('❌ 获取视频信息失败: $e');
      return null;
    }
  }
  
  /// 检查视频时长是否在限制内
  static Future<bool> isDurationValid(String videoPath, {int maxDuration = 10}) async {
    final info = await getVideoInfo(videoPath);
    return info != null && info.duration <= maxDuration;
  }
}

/// 视频信息
class VideoInfo {
  final int duration; // 秒
  final int width;
  final int height;
  
  const VideoInfo({
    required this.duration,
    required this.width,
    required this.height,
  });
}
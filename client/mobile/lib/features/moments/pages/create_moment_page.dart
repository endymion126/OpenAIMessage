import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/state/moments_state.dart';
import '../../../core/models/moment.dart';
import '../../../core/services/video_thumbnail_service.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/providers/dio_provider.dart';

/// 发布动态页面
class CreateMomentPage extends ConsumerStatefulWidget {
  const CreateMomentPage({super.key});

  @override
  ConsumerState<CreateMomentPage> createState() => _CreateMomentPageState();
}

class _CreateMomentPageState extends ConsumerState<CreateMomentPage> {
  final _textController = TextEditingController();
  final List<XFile> _selectedMedia = [];
  bool _isSubmitting = false;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    // 检查是否已有视频
    final hasVideo = _selectedMedia.any((f) => 
      f.path.endsWith('.mp4') || f.path.endsWith('.mov') || f.path.endsWith('.avi'));
    
    if (hasVideo) {
      // 提示用户需要先删除视频
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('图片和视频不能同时发布，请先删除视频')),
      );
      return;
    }
    
    if (_selectedMedia.length >= 9) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('最多只能选择9张图片')),
      );
      return;
    }

    try {
      final images = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        setState(() {
          final remaining = 9 - _selectedMedia.length;
          _selectedMedia.addAll(images.take(remaining));
        });
      }
    } catch (e) {
      debugPrint('❌ 选择图片失败: $e');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final video = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 10),
      );

      if (video != null) {
        setState(() {
          _selectedMedia.clear();
          _selectedMedia.add(video);
        });
      }
    } catch (e) {
      debugPrint('❌ 选择视频失败: $e');
    }
  }

  void _removeMedia(int index) {
    setState(() {
      _selectedMedia.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (_textController.text.trim().isEmpty && _selectedMedia.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入内容或选择媒体')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final authState = ref.read(authStateProvider);
      final token = authState is AuthAuthenticated ? authState.accessToken : null;

      if (token == null) {
        throw Exception('未登录');
      }

      // 上传媒体文件
      List<MomentMedia> mediaList = [];
      if (_selectedMedia.isNotEmpty) {
        mediaList = await _uploadMedia(token);
      }

      // 发布动态
      await ref.read(momentsProvider.notifier).createMoment(
        text: _textController.text.trim(),
        media: mediaList,
      );

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发布失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<List<MomentMedia>> _uploadMedia(String token) async {
    final dio = ref.read(dioProvider);
    List<MomentMedia> mediaList = [];

    for (final file in _selectedMedia) {
      final isVideo = file.path.endsWith('.mp4') || 
                      file.path.endsWith('.mov') ||
                      file.path.endsWith('.avi');

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path),
        'type': isVideo ? 'video' : 'image',
      });

      final response = await dio.post(
        '/v1/upload',
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        
        // 获取视频时长
        int? duration;
        if (isVideo) {
          final videoInfo = await VideoThumbnailService.getVideoInfo(file.path);
          duration = videoInfo?.duration;
        }
        
        mediaList.add(MomentMedia(
          type: isVideo ? MediaType.video : MediaType.image,
          url: data['url'],
          thumbnail: data['thumbnail'] ?? (isVideo ? data['url'] : null),
          duration: duration ?? (isVideo ? (data['metadata']?['duration'] as int?) : null),
        ));
      }
    }

    return mediaList;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper2,
      appBar: AppBar(
        backgroundColor: AppColors.paper2,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.warmInk),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          '发布动态',
          style: TextStyle(
            color: AppColors.warmInk,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton(
              onPressed: _isSubmitting ? null : _submit,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.cinnabar,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      '发布',
                      style: TextStyle(color: Colors.white),
                    ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 文本输入框
            TextField(
              controller: _textController,
              maxLines: 6,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: '分享此刻心情…',
                hintStyle: const TextStyle(color: AppColors.ink3),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 媒体选择按钮
            Row(
              children: [
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.image, color: AppColors.cinnabar),
                        SizedBox(height: 4),
                        Text(
                          '图片',
                          style: TextStyle(fontSize: 12, color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _pickVideo,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.videocam, color: AppColors.cinnabar),
                        SizedBox(height: 4),
                        Text(
                          '视频',
                          style: TextStyle(fontSize: 12, color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 已选择的媒体
            if (_selectedMedia.isNotEmpty)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _selectedMedia.length,
                itemBuilder: (context, index) {
                  final file = _selectedMedia[index];
                  final isVideo = file.path.endsWith('.mp4') ||
                      file.path.endsWith('.mov') ||
                      file.path.endsWith('.avi');

                  return Stack(
                    children: [
                      // 媒体预览
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: isVideo
                              ? Container(
                                  color: AppColors.paper2,
                                  child: const Icon(
                                    Icons.videocam,
                                    color: AppColors.ink3,
                                    size: 32,
                                  ),
                                )
                              : Image.file(
                                  File(file.path),
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                      // 删除按钮
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removeMedia(index),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),

            const SizedBox(height: 16),

            // 提示文字
            const Text(
              '提示：图片最多9张，视频最长10秒',
              style: TextStyle(fontSize: 12, color: AppColors.ink3),
            ),
          ],
        ),
      ),
    );
  }
}
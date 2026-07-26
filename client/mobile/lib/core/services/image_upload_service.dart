import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

/// 图片上传服务
class ImageUploadService {
  final Dio _dio;
  final String _baseUrl;
  final ImagePicker _picker = ImagePicker();

  ImageUploadService(this._dio, this._baseUrl);

  /// 选择图片（相册）
  Future<XFile?> pickFromGallery({
    int imageQuality = 85,
    double maxWidth = 1920,
    double maxHeight = 1920,
  }) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      return image;
    } catch (e) {
      debugPrint('❌ 选择图片失败: $e');
      return null;
    }
  }

  /// 拍照
  Future<XFile?> takePhoto({
    int imageQuality = 85,
    double maxWidth = 1920,
    double maxHeight = 1920,
  }) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      return image;
    } catch (e) {
      debugPrint('❌ 拍照失败: $e');
      return null;
    }
  }

  /// 压缩图片
  Future<File?> compressImage(
    File file, {
    int quality = 85,
    int maxWidth = 1920,
    int maxHeight = 1920,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final targetPath = p.join(
        dir.path,
        'compressed_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final compressedFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: quality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        format: CompressFormat.jpeg,
      );

      if (compressedFile != null) {
        return File(compressedFile.path);
      }
      return null;
    } catch (e) {
      debugPrint('❌ 压缩图片失败: $e');
      return null;
    }
  }

  /// 上传图片到服务器
  Future<UploadResult?> uploadImage(
    File file, {
    String? conversationId,
    Function(double)? onProgress,
  }) async {
    try {
      final fileName = p.basename(file.path);
      final fileSize = await file.length();

      debugPrint('📤 开始上传图片: $fileName, 大小: $fileSize bytes');

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName,
        ),
        'type': 'image',
        if (conversationId != null) 'conversation_id': conversationId,
      });

      final response = await _dio.post(
        '$_baseUrl/v1/upload',
        data: formData,
        onSendProgress: (sent, total) {
          if (onProgress != null) {
            onProgress(sent / total);
          }
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return UploadResult(
          url: data['url'] as String,
          thumbnail: data['thumbnail'] as String?,
          metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
        );
      }

      return null;
    } catch (e) {
      debugPrint('❌ 上传图片失败: $e');
      return null;
    }
  }

  /// 完整流程：选择 -> 压缩 -> 上传
  Future<UploadResult?> pickCompressAndUpload({
    required ImageSource source,
    String? conversationId,
    int imageQuality = 85,
    double maxWidth = 1920,
    double maxHeight = 1920,
    Function(double)? onProgress,
  }) async {
    // 1. 选择图片
    final XFile? xFile = source == ImageSource.gallery
        ? await pickFromGallery(
            imageQuality: imageQuality,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          )
        : await takePhoto(
            imageQuality: imageQuality,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          );

    if (xFile == null) {
      debugPrint('⚠️ 未选择图片');
      return null;
    }

    // 2. 压缩图片（如果需要）
    File file = File(xFile.path);
    final fileSize = await file.length();
    
    // 大于 1MB 才压缩
    if (fileSize > 1024 * 1024) {
      final compressed = await compressImage(
        file,
        quality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (compressed != null) {
        file = compressed;
        debugPrint('✅ 图片已压缩');
      }
    }

    // 3. 上传图片
    return await uploadImage(
      file,
      conversationId: conversationId,
      onProgress: onProgress,
    );
  }

  /// 生成缩略图
  Future<File?> generateThumbnail(File file, {int size = 200}) async {
    try {
      final dir = await getTemporaryDirectory();
      final targetPath = p.join(
        dir.path,
        'thumb_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final thumbnail = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 85,
        maxWidth: size,
        maxHeight: size,
        format: CompressFormat.jpeg,
      );

      if (thumbnail != null) {
        return File(thumbnail.path);
      }
      return null;
    } catch (e) {
      debugPrint('❌ 生成缩略图失败: $e');
      return null;
    }
  }
}

/// 上传结果
class UploadResult {
  final String url;
  final String? thumbnail;
  final Map<String, dynamic> metadata;

  UploadResult({
    required this.url,
    this.thumbnail,
    required this.metadata,
  });
}
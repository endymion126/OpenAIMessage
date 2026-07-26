import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/moment.dart';
import '../providers/dio_provider.dart';

/// 朋友圈服务
class MomentsService {
  final Dio _dio;
  
  MomentsService(this._dio);
  
  /// 获取动态列表
  Future<List<Moment>> getMoments({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/v1/moments',
        queryParameters: {
          'limit': limit,
          'offset': offset,
        },
      );
      
      if (response.statusCode != 200) {
        throw Exception('获取动态失败: ${response.statusCode}');
      }
      
      // 处理 null 的情况
      final data = response.data['data'];
      if (data == null || data is! List) {
        return [];
      }
      
      return (data as List<dynamic>)
          .map((m) => Moment.fromJson(m as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('❌ 获取动态列表失败: $e');
      rethrow;
    }
  }
  
  /// 创建动态
  Future<Moment> createMoment({
    required String text,
    List<MomentMedia>? media,
    String visibility = 'friends',
  }) async {
    try {
      final content = {
        'text': text,
        'media': media?.map((m) => m.toJson()).toList(),
      };
      
      final response = await _dio.post(
        '/v1/moments',
        data: {
          'origin': 'human',
          'content': content,
          'visibility': visibility,
        },
      );
      
      if (response.statusCode != 201) {
        throw Exception('创建动态失败: ${response.statusCode}');
      }
      
      // 返回完整的动态对象
      return Moment.fromJson(response.data);
    } catch (e) {
      debugPrint('❌ 创建动态失败: $e');
      rethrow;
    }
  }
  
  /// 点赞
  Future<Interaction> likeMoment(String momentId) async {
    try {
      final response = await _dio.post(
        '/v1/moments/$momentId/interactions',
        data: {
          'kind': 'like',
          'actor_type': 'human',
        },
      );
      
      if (response.statusCode != 201) {
        throw Exception('点赞失败: ${response.statusCode}');
      }
      
      return Interaction.fromJson(response.data);
    } catch (e) {
      debugPrint('❌ 点赞失败: $e');
      rethrow;
    }
  }
  
  /// 取消点赞
  Future<void> unlikeMoment(String momentId, String interactionId) async {
    try {
      final response = await _dio.delete(
        '/v1/moments/$momentId/interactions/$interactionId',
      );
      
      if (response.statusCode != 200) {
        throw Exception('取消点赞失败: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ 取消点赞失败: $e');
      rethrow;
    }
  }
  
  /// 评论
  Future<Interaction> commentMoment({
    required String momentId,
    required String content,
  }) async {
    try {
      final response = await _dio.post(
        '/v1/moments/$momentId/interactions',
        data: {
          'kind': 'comment',
          'content': content,
          'actor_type': 'human',
        },
      );
      
      if (response.statusCode != 201) {
        throw Exception('评论失败: ${response.statusCode}');
      }
      
      return Interaction.fromJson(response.data);
    } catch (e) {
      debugPrint('❌ 评论失败: $e');
      rethrow;
    }
  }
  
  /// 删除动态
  Future<void> deleteMoment(String momentId) async {
    try {
      final response = await _dio.delete('/v1/moments/$momentId');
      
      if (response.statusCode != 200) {
        throw Exception('删除动态失败: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ 删除动态失败: $e');
      rethrow;
    }
  }
  
  /// 删除评论
  Future<void> deleteComment(String momentId, String interactionId) async {
    try {
      final response = await _dio.delete(
        '/v1/moments/$momentId/interactions/$interactionId',
      );
      
      if (response.statusCode != 200) {
        throw Exception('删除评论失败: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ 删除评论失败: $e');
      rethrow;
    }
  }
}

/// 朋友圈服务 Provider
final momentsServiceProvider = Provider<MomentsService>((ref) {
  final dio = ref.watch(dioProvider);
  return MomentsService(dio);
});
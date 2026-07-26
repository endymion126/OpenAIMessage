import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/moment.dart';
import '../services/moments_service.dart';

/// 朋友圈状态
class MomentsState {
  final List<Moment> moments;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final bool hasMore;
  
  const MomentsState({
    this.moments = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.hasMore = true,
  });
  
  MomentsState copyWith({
    List<Moment>? moments,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool? hasMore,
  }) {
    return MomentsState(
      moments: moments ?? this.moments,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

/// 朋友圈状态管理
class MomentsNotifier extends StateNotifier<MomentsState> {
  final MomentsService _service;
  int _offset = 0;
  static const int _limit = 20;
  
  MomentsNotifier(this._service) : super(const MomentsState());
  
  /// 刷新动态列表
  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    _offset = 0;
    
    try {
      final moments = await _service.getMoments(limit: _limit, offset: 0);
      state = state.copyWith(
        moments: moments,
        isLoading: false,
        hasMore: moments.length >= _limit,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
  
  /// 加载更多
  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    
    state = state.copyWith(isLoadingMore: true);
    _offset += _limit;
    
    try {
      final newMoments = await _service.getMoments(limit: _limit, offset: _offset);
      state = state.copyWith(
        moments: [...state.moments, ...newMoments],
        isLoadingMore: false,
        hasMore: newMoments.length >= _limit,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false);
      _offset -= _limit; // 回退 offset
    }
  }
  
  /// 点赞
  Future<void> likeMoment(String momentId, String currentUserId) async {
    try {
      final interaction = await _service.likeMoment(momentId);
      
      // 更新本地状态
      final moments = state.moments.map((m) {
        if (m.id == momentId) {
          return Moment(
            id: m.id,
            userId: m.userId,
            origin: m.origin,
            content: m.content,
            mediaIds: m.mediaIds,
            visibility: m.visibility,
            createdAt: m.createdAt,
            user: m.user,
            likes: m.likes + 1,
            comments: m.comments,
            interactions: [...?m.interactions, interaction],
          );
        }
        return m;
      }).toList();
      
      state = state.copyWith(moments: moments);
    } catch (e) {
      rethrow;
    }
  }
  
  /// 取消点赞
  Future<void> unlikeMoment(String momentId, String interactionId) async {
    try {
      await _service.unlikeMoment(momentId, interactionId);
      
      // 更新本地状态
      final moments = state.moments.map((m) {
        if (m.id == momentId) {
          final interactions = m.interactions?.where((i) => i.id != interactionId).toList();
          return Moment(
            id: m.id,
            userId: m.userId,
            origin: m.origin,
            content: m.content,
            mediaIds: m.mediaIds,
            visibility: m.visibility,
            createdAt: m.createdAt,
            user: m.user,
            likes: m.likes - 1,
            comments: m.comments,
            interactions: interactions,
          );
        }
        return m;
      }).toList();
      
      state = state.copyWith(moments: moments);
    } catch (e) {
      rethrow;
    }
  }
  
  /// 评论
  Future<void> commentMoment(String momentId, String content) async {
    try {
      final interaction = await _service.commentMoment(
        momentId: momentId,
        content: content,
      );
      
      // 更新本地状态
      final moments = state.moments.map((m) {
        if (m.id == momentId) {
          return Moment(
            id: m.id,
            userId: m.userId,
            origin: m.origin,
            content: m.content,
            mediaIds: m.mediaIds,
            visibility: m.visibility,
            createdAt: m.createdAt,
            user: m.user,
            likes: m.likes,
            comments: m.comments + 1,
            interactions: [...?m.interactions, interaction],
          );
        }
        return m;
      }).toList();
      
      state = state.copyWith(moments: moments);
    } catch (e) {
      rethrow;
    }
  }
  
  /// 发布动态
  Future<void> createMoment({
    required String text,
    List<MomentMedia>? media,
  }) async {
    try {
      final moment = await _service.createMoment(text: text, media: media);
      
      // 插入到列表开头
      state = state.copyWith(
        moments: [moment, ...state.moments],
      );
    } catch (e) {
      rethrow;
    }
  }
}

/// 朋友圈状态 Provider
final momentsProvider = StateNotifierProvider<MomentsNotifier, MomentsState>((ref) {
  final service = ref.watch(momentsServiceProvider);
  return MomentsNotifier(service);
});
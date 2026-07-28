import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/state/moments_state.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/models/moment.dart';
import '../widgets/moment_card.dart';

/// 朋友圈页面
class MomentsPage extends ConsumerStatefulWidget {
  const MomentsPage({super.key});

  @override
  ConsumerState<MomentsPage> createState() => _MomentsPageState();
}

class _MomentsPageState extends ConsumerState<MomentsPage> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // 加载动态列表
    Future.microtask(() {
      ref.read(momentsProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(momentsProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final momentsState = ref.watch(momentsProvider);
    final authState = ref.watch(authStateProvider);
    final currentUserId = authState is AuthAuthenticated ? authState.user.id : null;

    return Scaffold(
      backgroundColor: AppColors.paper2,
      appBar: AppBar(
        backgroundColor: AppColors.paper2,
        elevation: 0,
        title: const Text(
          '朋友圈',
          style: TextStyle(
            color: AppColors.warmInk,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt, color: AppColors.warmInk),
            onPressed: () => context.push('/moments/create'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(momentsProvider.notifier).refresh(),
        child: _buildBody(momentsState, currentUserId),
      ),
    );
  }

  Widget _buildBody(MomentsState state, String? currentUserId) {
    if (state.isLoading && state.moments.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.cinnabar),
      );
    }

    if (state.error != null && state.moments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.ink3),
            const SizedBox(height: 16),
            Text(
              '加载失败',
              style: const TextStyle(color: AppColors.ink3),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.read(momentsProvider.notifier).refresh(),
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (state.moments.isEmpty) {
      return const Center(
        child: Text(
          '暂无动态',
          style: TextStyle(color: AppColors.ink3),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: state.moments.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.moments.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.cinnabar,
                ),
              ),
            ),
          );
        }

        final moment = state.moments[index];
        final isLiked = moment.isLikedBy(currentUserId ?? '');
        return Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: MomentCard(
            moment: moment,
            isLiked: isLiked,
            currentUserId: currentUserId,
            onLike: () => _handleLike(moment, currentUserId),
            onComment: (content) => _handleComment(moment.id, content),
          ),
        );
      },
    );
  }

  Future<void> _handleLike(moment, String? currentUserId) async {
    if (currentUserId == null) return;

    final notifier = ref.read(momentsProvider.notifier);
    final isLiked = moment.isLikedBy(currentUserId);

    try {
      if (isLiked) {
        // 找到点赞记录
        final likeInteraction = moment.interactions?.firstWhere(
          (i) => i.kind == InteractionKind.like && i.actorUid == currentUserId,
        );
        if (likeInteraction != null) {
          await notifier.unlikeMoment(moment.id, likeInteraction.id);
        }
      } else {
        await notifier.likeMoment(moment.id, currentUserId);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    }
  }

  Future<void> _handleComment(String momentId, String content) async {
    if (content.trim().isEmpty) return;

    try {
      await ref.read(momentsProvider.notifier).commentMoment(momentId, content);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('评论失败: $e')),
        );
      }
    }
  }
}
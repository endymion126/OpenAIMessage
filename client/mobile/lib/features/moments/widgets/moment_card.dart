import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../shared/theme/app_theme.dart';
import '../../../core/models/moment.dart';
import '../pages/image_preview_page.dart';

/// 动态卡片组件
class MomentCard extends StatefulWidget {
  final Moment moment;
  final String? currentUserId;
  final VoidCallback? onLike;
  final Function(String content)? onComment;
  final VoidCallback? onTap;

  const MomentCard({
    super.key,
    required this.moment,
    this.currentUserId,
    this.onLike,
    this.onComment,
    this.onTap,
  });

  @override
  State<MomentCard> createState() => _MomentCardState();
}

class _MomentCardState extends State<MomentCard> {
  bool _showCommentInput = false;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLiked = widget.moment.isLikedBy(widget.currentUserId);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 用户信息
            _buildUserInfo(),
            
            const SizedBox(height: 12),
            
            // 文字内容
            if (widget.moment.content.text?.isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  widget.moment.content.text!,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.warmInk,
                    height: 1.5,
                  ),
                ),
              ),
            
            // 媒体内容
            if (widget.moment.content.media?.isNotEmpty ?? false)
              _buildMediaGrid(),
            
            const SizedBox(height: 12),
            
            // 时间和互动按钮
            _buildInteractionBar(isLiked),
            
            // 评论框（点赞 + 评论）
            if (widget.moment.likes > 0 || _hasComments())
              Container(
                margin: const EdgeInsets.only(top: 9),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCF8F0), // cream 奶油色
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.moment.likes > 0) _buildLikesList(),
                    if (_hasComments()) _buildCommentsList(),
                  ],
                ),
              ),
            
            // 评论输入框
            if (_showCommentInput)
              _buildCommentInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildUserInfo() {
    return Row(
      children: [
        // 头像
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.pine,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: widget.moment.user?.avatar != null
                ? CachedNetworkImage(
                    imageUrl: widget.moment.user!.avatar!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: AppColors.pine,
                      child: const Icon(Icons.person, color: Colors.white, size: 20),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: AppColors.pine,
                      child: const Icon(Icons.person, color: Colors.white, size: 20),
                    ),
                  )
                : const Icon(Icons.person, color: Colors.white, size: 20),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.moment.user?.nickname ?? '未知用户',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.warmInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                timeago.format(widget.moment.createdAt, locale: 'zh'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.ink3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMediaGrid() {
    final media = widget.moment.content.media!;
    final count = media.length;

    if (count == 1) {
      return _buildMediaItem(media[0]);
    }

    // 2-9 张图片的网格布局
    final crossAxisCount = count <= 2 ? 2 : (count <= 4 ? 2 : 3);
    final maxItems = crossAxisCount == 2 ? 4 : 9;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: media.length > maxItems ? maxItems : media.length,
      itemBuilder: (context, index) {
        return _buildMediaItem(media[index]);
      },
    );
  }

  Widget _buildMediaItem(MomentMedia media) {
    if (media.type == MediaType.video) {
      return GestureDetector(
        onTap: () {
          // TODO: 播放视频
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 视频封面
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: media.thumbnail != null
                  ? CachedNetworkImage(
                      imageUrl: media.thumbnail!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: AppColors.paper2,
                      child: const Icon(Icons.videocam, color: AppColors.ink3),
                    ),
            ),
            // 播放按钮
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.play_arrow, color: Colors.white),
            ),
            // 时长标签
            if (media.duration != null)
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${media.duration}s',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // 图片 - 添加预览功能
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ImagePreviewPage(imageUrl: media.url),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: media.url,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: AppColors.paper2,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            color: AppColors.paper2,
            child: const Icon(Icons.broken_image, color: AppColors.ink3),
          ),
        ),
      ),
    );
  }

  Widget _buildInteractionBar(bool isLiked) {
    return Row(
      children: [
        Expanded(
          child: Text(
            timeago.format(widget.moment.createdAt, locale: 'zh'),
            style: const TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
        ),
        // 点赞按钮
        GestureDetector(
          onTap: widget.onLike,
          child: Row(
            children: [
              Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                size: 18,
                color: isLiked ? AppColors.cinnabar : AppColors.ink3,
              ),
              const SizedBox(width: 4),
              Text(
                '${widget.moment.likes}',
                style: TextStyle(
                  fontSize: 13,
                  color: isLiked ? AppColors.cinnabar : AppColors.ink3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // 评论按钮
        GestureDetector(
          onTap: () {
            setState(() {
              _showCommentInput = !_showCommentInput;
            });
          },
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_outline, size: 18, color: AppColors.ink3),
              const SizedBox(width: 4),
              Text(
                '${widget.moment.comments}',
                style: const TextStyle(fontSize: 13, color: AppColors.ink3),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLikesList() {
    final likes = widget.moment.interactions
        ?.where((i) => i.kind == InteractionKind.like)
        .toList() ?? [];

    if (likes.isEmpty) return const SizedBox.shrink();

    // 点赞列表：显示前几个名字 + 总数
    final displayNames = likes.take(3).map((l) => l.nickname ?? '用户').toList();
    final remaining = likes.length - displayNames.length;
    final likeText = remaining > 0 
        ? '${displayNames.join('、')} 等 ${likes.length} 人'
        : displayNames.join('、');

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          const Text('♥ ', style: TextStyle(fontSize: 12, color: Color(0xFF6A4830))),
          Expanded(
            child: Text(
              likeText,
              style: const TextStyle(fontSize: 12, color: Color(0xFF6A4830), fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasComments() {
    return widget.moment.interactions?.any((i) => i.kind == InteractionKind.comment) ?? false;
  }

  Widget _buildCommentsList() {
    final comments = widget.moment.interactions
        ?.where((i) => i.kind == InteractionKind.comment)
        .toList() ?? [];

    if (comments.isEmpty) return const SizedBox.shrink();

    return Column(
      children: comments.map((comment) {
        return Padding(
          padding: const EdgeInsets.only(top: 5),
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: comment.nickname ?? '用户',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF6A4830),
                  ),
                ),
                const TextSpan(
                  text: '：',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF5C4030)),
                ),
                TextSpan(
                  text: comment.content ?? '',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF5C4030)),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCommentInput() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: '写评论…',
                hintStyle: const TextStyle(color: AppColors.ink3),
                filled: true,
                fillColor: AppColors.paper2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  widget.onComment?.call(value);
                  _commentController.clear();
                  setState(() {
                    _showCommentInput = false;
                  });
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              final content = _commentController.text.trim();
              if (content.isNotEmpty) {
                widget.onComment?.call(content);
                _commentController.clear();
                setState(() {
                  _showCommentInput = false;
                });
              }
            },
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.cinnabar,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.send, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
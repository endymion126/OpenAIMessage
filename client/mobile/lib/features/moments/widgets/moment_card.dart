import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../shared/theme/app_theme.dart';
import '../../../core/models/moment.dart';
import '../../chat/widgets/video_player_page.dart';
import 'dart:ui';

class MomentCard extends StatefulWidget {
  final Moment moment;
  final VoidCallback? onLike;
  final Function(String content)? onComment;
  final bool isLiked;
  final String? currentUserId;

  const MomentCard({
    super.key,
    required this.moment,
    this.onLike,
    this.onComment,
    this.isLiked = false,
    this.currentUserId,
  });

  @override
  State<MomentCard> createState() => _MomentCardState();
}

class _MomentCardState extends State<MomentCard> {
  bool _showCommentInput = false;
  final _commentController = TextEditingController();

  bool _hasComments() {
    return widget.moment.interactions?.any((i) => i.kind == InteractionKind.comment) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头像
          _buildAvatar(),
          const SizedBox(width: 12),
          // 内容区
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 用户名
                _buildUserName(),
                const SizedBox(height: 4),
                // 文字内容
                if (widget.moment.content.text?.isNotEmpty ?? false)
                  Text(
                    widget.moment.content.text!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF5C4030),
                      height: 1.7,
                    ),
                  ),
                // 媒体内容
                if (widget.moment.content.media?.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: 9),
                    child: _buildMediaGrid(),
                  ),
                // 时间
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: _buildTime(),
                ),
                // 评论框
                if (widget.moment.likes > 0 || _hasComments())
                  _buildCommentBox(),
                // 互动按钮
                _buildActionButtons(),
                // 评论输入框
                if (_showCommentInput) _buildCommentInput(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.pine,
        borderRadius: BorderRadius.circular(21),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: widget.moment.user?.avatar != null
            ? CachedNetworkImage(
                imageUrl: widget.moment.user!.avatar!,
                width: 42,
                height: 42,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: AppColors.pine,
                ),
                errorWidget: (context, url, error) => Container(
                  color: AppColors.pine,
                  child: Center(
                    child: Text(
                      widget.moment.user?.nickname?.substring(0, 1) ?? '匿',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  widget.moment.user?.nickname?.substring(0, 1) ?? '匿',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildUserName() {
    return Text(
      widget.moment.user?.nickname ?? '用户',
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: Color(0xFF5C4030),
      ),
    );
  }

  Widget _buildMediaGrid() {
    final media = widget.moment.content.media!;
    final count = media.length;

    if (count == 1) {
      return _buildSingleMedia(media[0]);
    }

    // 2-9 张图片的网格布局
    final crossAxisCount = count <= 4 ? 2 : 3;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 5,
          mainAxisSpacing: 5,
        ),
        itemCount: count,
        itemBuilder: (context, index) => _buildMediaItem(media[index]),
      ),
    );
  }

  Widget _buildSingleMedia(MomentMedia media) {
    return GestureDetector(
      onTap: () {
        if (media.type == MediaType.image) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ImagePreviewPage(imageUrl: media.url),
            ),
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: media.type == MediaType.video
            ? GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VideoPlayerPage(videoUrl: media.url),
                    ),
                  );
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 9:16 比例缩略图
                    AspectRatio(
                      aspectRatio: 9 / 16,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: media.thumbnail ?? media.url,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.play_arrow, color: Colors.white),
                    ),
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
              )
            : CachedNetworkImage(
                imageUrl: media.url,
                width: 250,
                height: 150,
                fit: BoxFit.cover,
              ),
      ),
    );
  }

  Widget _buildMediaItem(MomentMedia media) {
    return GestureDetector(
      onTap: () {
        if (media.type == MediaType.image) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ImagePreviewPage(imageUrl: media.url),
            ),
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: media.url,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(color: AppColors.paper2),
          errorWidget: (context, url, error) => Container(
            color: AppColors.paper2,
            child: const Icon(Icons.error_outline, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  Widget _buildTime() {
    return Text(
      timeago.format(widget.moment.createdAt, locale: 'zh'),
      style: const TextStyle(
        fontSize: 11,
        color: AppColors.ink3,
      ),
    );
  }

  Widget _buildCommentBox() {
    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF8F0), // cream 奶油色
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 点赞列表
          if (widget.moment.likes > 0) _buildLikesList(),
          // 评论列表
          if (_hasComments()) _buildCommentsList(),
        ],
      ),
    );
  }

  Widget _buildLikesList() {
    final likes = widget.moment.interactions
        ?.where((i) => i.kind == InteractionKind.like)
        .toList() ?? [];

    if (likes.isEmpty) return const SizedBox.shrink();

    final displayNames = likes.take(3).map((l) {
      // 当前用户显示"我"
      if (widget.currentUserId != null && l.actorUid == widget.currentUserId) {
        return '我';
      }
      return l.nickname ?? '用户';
    }).toList();
    final remaining = likes.length - displayNames.length;
    final likeText = remaining > 0 
        ? '${displayNames.join('、')} 等 ${likes.length} 人'
        : displayNames.join('、');

    return Text(
      '♥ $likeText',
      style: const TextStyle(
        fontSize: 12,
        color: Color(0xFF6A4830),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildCommentsList() {
    final comments = widget.moment.interactions
        ?.where((i) => i.kind == InteractionKind.comment)
        .toList() ?? [];

    if (comments.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: comments.map((comment) {
          // 当前用户显示"我"
          final displayName = comment.actorUid == widget.currentUserId
              ? '我'
              : comment.nickname ?? '用户';
          return Padding(
            padding: const EdgeInsets.only(top: 5),
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: displayName,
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
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // 点赞按钮
          GestureDetector(
            onTap: widget.onLike,
            child: Text(
              widget.isLiked ? '♥ 已赞' : '♡ 点赞',
              style: TextStyle(
                fontSize: 11.5,
                color: widget.isLiked ? AppColors.cinnabar : AppColors.ink2,
              ),
            ),
          ),
          const SizedBox(width: 14),
          // 评论按钮
          GestureDetector(
            onTap: () {
              setState(() {
                _showCommentInput = !_showCommentInput;
              });
            },
            child: const Text(
              '评论',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.ink2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF8F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: const InputDecoration(
                hintText: '写下你的评论...',
                hintStyle: TextStyle(color: AppColors.ink3, fontSize: 13),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13, color: AppColors.warmInk),
            ),
          ),
          GestureDetector(
            onTap: () {
              if (_commentController.text.isNotEmpty) {
                widget.onComment?.call(_commentController.text);
                _commentController.clear();
                setState(() {
                  _showCommentInput = false;
                });
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.coral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '发送',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ImagePreviewPage extends StatelessWidget {
  final String imageUrl;

  const ImagePreviewPage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
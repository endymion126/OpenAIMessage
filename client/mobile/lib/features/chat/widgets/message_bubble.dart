import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/models/message.dart';
import '../../../core/services/audio_player_service.dart';
import 'video_player_page.dart';

/// 消息气泡组件
class MessageBubble extends StatefulWidget {
  final Message message;
  final String? currentUserId;
  final VoidCallback? onRetry;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Message? replyTo;
  final bool isGroup;

  const MessageBubble({
    super.key,
    required this.message,
    this.currentUserId,
    this.onRetry,
    this.onTap,
    this.onLongPress,
    this.replyTo,
    this.isGroup = false,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _isPlaying = false;

  @override
  Widget build(BuildContext context) {
    if (widget.message.isMe(widget.currentUserId)) {
      return _buildMyMessage();
    } else {
      return _buildPeerMessage();
    }
  }

  Widget _buildMyMessage() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(child: _buildMessageContent(isMe: true)),
          const SizedBox(width: 8),
          _buildAvatar(),
        ],
      ),
    );
  }

  Widget _buildPeerMessage() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatar(),
          const SizedBox(width: 8),
          Flexible(child: _buildMessageContent(isMe: false)),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.pine,
        borderRadius: BorderRadius.circular(17),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: widget.message.senderAvatar != null
            ? CachedNetworkImage(
                imageUrl: widget.message.senderAvatar!,
                width: 34,
                height: 34,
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
    );
  }

  Widget _buildMessageContent({required bool isMe}) {
    final isAgent = widget.message.senderType == 'agent';

    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        // 群聊显示昵称
        if (widget.isGroup && widget.message.senderName != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              widget.message.senderName!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.ink3,
              ),
            ),
          ),
        // AI 分身角标
        if (isAgent)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFE88B6B).withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.smart_toy, size: 10, color: Color(0xFFE88B6B)),
                  SizedBox(width: 2),
                  Text(
                    'AI 分身',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFFE88B6B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        // 消息气泡
        GestureDetector(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isMe ? AppColors.cinnabar : AppColors.paper2,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _buildMessageBody(),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBody() {
    switch (widget.message.body.type) {
      case 'text':
        return Text(
          widget.message.body.content ?? '',
          style: TextStyle(
            color: widget.message.isMe(widget.currentUserId) ? Colors.white : AppColors.warmInk,
          ),
        );
      case 'image':
        return _buildImageMessage();
      case 'video':
        return _buildVideoMessage();
      case 'audio':
        return _buildVoiceMessage();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildImageMessage() {
    final url = widget.message.body.url;
    final thumbnail = widget.message.body.thumbnail;

    if (url == null) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () => _showImagePreview(url),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: url,
          width: 200,
          height: 150,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            width: 200,
            height: 150,
            color: AppColors.paper2,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            width: 200,
            height: 150,
            color: AppColors.paper2,
            child: const Icon(Icons.broken_image, color: AppColors.ink3),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoMessage() {
    final url = widget.message.body.url;
    final thumbnail = widget.message.body.thumbnail;

    if (url == null) {
      return const SizedBox.shrink();
    }

    return Builder(
      builder: (context) => GestureDetector(
        onTap: () => _showVideoPlayer(context, url),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 9:16 比例缩略图
            AspectRatio(
              aspectRatio: 9 / 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: thumbnail != null
                    ? CachedNetworkImage(
                        imageUrl: thumbnail,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: AppColors.paper2,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: AppColors.paper2,
                          child: const Icon(Icons.video_library, color: AppColors.ink3),
                        ),
                      )
                    : Container(
                        color: AppColors.paper2,
                        child: const Icon(Icons.video_library, color: AppColors.ink3),
                      ),
              ),
            ),
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 30,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceMessage() {
    final url = widget.message.body.url;
    final duration = widget.message.body.metadata?['duration'] as int? ?? 0;

    if (url == null) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () => _playAudio(url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              size: 24,
              color: AppColors.cinnabar,
            ),
            const SizedBox(width: 8),
            Container(
              width: 100,
              height: 24,
              decoration: BoxDecoration(
                color: _isPlaying
                    ? AppColors.cinnabar.withOpacity(0.2)
                    : AppColors.line.withOpacity(0.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: _isPlaying
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(
                        12,
                        (i) => Container(
                          width: 2,
                          height: 6 + (i % 3) * 4.0,
                          decoration: BoxDecoration(
                            color: AppColors.cinnabar.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Text(
              '$duration"',
              style: const TextStyle(fontSize: 12, color: AppColors.warmInk),
            ),
          ],
        ),
      ),
    );
  }

  void _showImagePreview(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: PhotoView(
            imageProvider: CachedNetworkImageProvider(url),
          ),
        ),
      ),
    );
  }

  void _showVideoPlayer(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerPage(
          videoUrl: url,
          thumbnailUrl: widget.message.body.thumbnail,
        ),
      ),
    );
  }

  void _playAudio(String url) async {
    try {
      if (_isPlaying) {
        await AudioPlayerService.instance.stop();
        setState(() => _isPlaying = false);
      } else {
        final success = await AudioPlayerService.instance.play(url);
        if (success) {
          setState(() => _isPlaying = true);
        }
      }
    } catch (e) {
      debugPrint('❌ 音频播放失败: $e');
    }
  }
}
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/models/message.dart';
import 'video_player_page.dart';

/// 消息气泡组件
class MessageBubble extends StatelessWidget {
  final Message message;
  final String? currentUserId;
  final VoidCallback? onRetry;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Message? replyTo;
  final bool isGroup;  // 新增：是否是群聊

  const MessageBubble({
    super.key,
    required this.message,
    this.currentUserId,
    this.onRetry,
    this.onTap,
    this.onLongPress,
    this.replyTo,
    this.isGroup = false,  // 默认不是群聊
  });

  @override
  Widget build(BuildContext context) {
    debugPrint('🔍 MessageBubble: isGroup=$isGroup, senderName=${message.senderName}, senderAvatar=${message.senderAvatar}');
    
    if (message.isMe(currentUserId)) {
      return _buildMyMessage();
    } else {
      return _buildPeerMessage();
    }
  }

  Widget _buildMyMessage() {
    final isRead = message.readBy != null && message.readBy!.isNotEmpty;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (message.status == MessageStatus.sending)
            _buildStatusIndicator()
          else if (message.status == MessageStatus.failed)
            _buildRetryButton()
          else
            _buildReadStatus(isRead),
          const SizedBox(width: 4),
          Flexible(child: _buildMessageContent(isMe: true)),
        ],
      ),
    );
  }

  Widget _buildPeerMessage() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,  // 改为 start，适应昵称
        children: [
          // 头像
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.pine,
              borderRadius: BorderRadius.circular(17),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: message.senderAvatar != null && message.senderAvatar!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: message.senderAvatar!,
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => _buildDefaultAvatar(),
                      errorWidget: (context, url, error) => _buildDefaultAvatar(),
                    )
                  : _buildDefaultAvatar(),
            ),
          ),
          const SizedBox(width: 9),
          Flexible(child: _buildMessageContent(isMe: false)),
        ],
      ),
    );
  }
  
  /// 构建默认头像
  Widget _buildDefaultAvatar() {
    return Center(
      child: Text(
        message.senderName != null && message.senderName!.isNotEmpty
            ? message.senderName![0]  // 显示昵称首字
            : (message.senderType == 'agent' ? 'AI' : '友'),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildMessageContent({required bool isMe}) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // 群聊时显示发送者昵称
          if (!isMe && isGroup && message.senderName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                message.senderName!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.ink2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          // 消息气泡
          Container(
            constraints: BoxConstraints(
              maxWidth: 280,
            ),
            padding: _getPadding(),
            decoration: BoxDecoration(
              color: isMe ? null : AppColors.cream,
              gradient: isMe
                  ? LinearGradient(
                      colors: [
                        AppColors.cinnabar.withOpacity(0.15),
                        AppColors.cinnabar.withOpacity(0.08)
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 引用消息
                if (replyTo != null) _buildReplyPreview(),
                // 消息内容
                _buildBody(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (message.body.type) {
      case 'text':
        return Text(
          message.body.content ?? '',
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.warmInk,
            height: 1.4,
          ),
        );
      case 'image':
        return _buildImageMessage();
      case 'video':
        return _buildVideoMessage();
      case 'voice':
        return _buildVoiceMessage();
      default:
        return Text(
          message.body.content ?? '[未知消息类型]',
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.ink2,
          ),
        );
    }
  }

  Widget _buildImageMessage() {
    final url = message.body.url;
    final thumbnail = message.body.thumbnail;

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
    final url = message.body.url;
    final thumbnail = message.body.thumbnail;
    
    if (url == null) {
      return const SizedBox.shrink();
    }

    return Builder(
      builder: (context) => GestureDetector(
        onTap: () => _showVideoPlayer(context, url),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: thumbnail != null
                  ? CachedNetworkImage(
                      imageUrl: thumbnail,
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
                        child: const Icon(Icons.video_library, color: AppColors.ink3),
                      ),
                    )
                  : Container(
                      width: 200,
                      height: 150,
                      color: AppColors.paper2,
                      child: const Icon(Icons.video_library, color: AppColors.ink3),
                    ),
            ),
            // 播放按钮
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
  
  /// 显示视频播放器
  void _showVideoPlayer(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerPage(
          videoUrl: url,
          thumbnailUrl: message.body.thumbnail,
        ),
      ),
    );
  }

  Widget _buildVoiceMessage() {
    final duration = message.body.metadata?['duration'] ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.play_arrow, size: 24, color: AppColors.warmInk),
          const SizedBox(width: 8),
          Container(
            width: 100,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.line.withOpacity(0.5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${duration}s',
            style: const TextStyle(fontSize: 12, color: AppColors.ink2),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.paper2,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: AppColors.cinnabar, width: 3)),
      ),
      child: Text(
        replyTo?.body.content ?? '[原消息]',
        style: const TextStyle(fontSize: 12, color: AppColors.ink2),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildStatusIndicator() {
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  Widget _buildRetryButton() {
    return GestureDetector(
      onTap: onRetry,
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: AppColors.cinnabar,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.refresh, size: 12, color: Colors.white),
      ),
    );
  }

  Widget _buildReadStatus(bool isRead) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.done_all,
          size: 14,
          color: isRead ? AppColors.cinnabar : AppColors.ink3,
        ),
      ],
    );
  }

  EdgeInsets _getPadding() {
    switch (message.body.type) {
      case 'image':
      case 'video':
        return EdgeInsets.zero;
      default:
        return const EdgeInsets.symmetric(horizontal: 14, vertical: 10);
    }
  }

  void _showImagePreview(String url) {
    // 使用 Navigator 跳转到图片预览页面
    // 需要在使用 MessageBubble 的地方传入 context
    // 这里提供回调方式
    if (onTap != null) {
      onTap!();
    }
  }
}

/// 图片预览页面
class ImagePreviewPage extends StatefulWidget {
  final String imageUrl;
  final String? thumbnailUrl;

  const ImagePreviewPage({
    super.key,
    required this.imageUrl,
    this.thumbnailUrl,
  });

  @override
  State<ImagePreviewPage> createState() => _ImagePreviewPageState();
}

class _ImagePreviewPageState extends State<ImagePreviewPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Center(
          child: PhotoView(
            imageProvider: CachedNetworkImageProvider(widget.imageUrl),
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
            initialScale: PhotoViewComputedScale.contained,
            loadingBuilder: (context, event) => Center(
              child: CircularProgressIndicator(
                value: event?.expectedTotalBytes != null
                    ? event!.cumulativeBytesLoaded / event.expectedTotalBytes!
                    : null,
                color: Colors.white,
              ),
            ),
            errorBuilder: (context, error, stackTrace) => const Center(
              child: Icon(Icons.broken_image, color: Colors.white, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/foundation.dart';

/// 媒体类型
enum MediaType { image, video }

/// 媒体内容
class MomentMedia {
  final MediaType type;
  final String url;
  final String? thumbnail;
  final int? duration; // 视频时长（秒）
  
  const MomentMedia({
    required this.type,
    required this.url,
    this.thumbnail,
    this.duration,
  });
  
  factory MomentMedia.fromJson(Map<String, dynamic> json) {
    return MomentMedia(
      type: json['type'] == 'video' ? MediaType.video : MediaType.image,
      url: json['url'] as String,
      thumbnail: json['thumbnail'] as String?,
      duration: json['duration'] as int?,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'type': type == MediaType.video ? 'video' : 'image',
      'url': url,
      'thumbnail': thumbnail,
      'duration': duration,
    };
  }
}

/// 动态内容
class MomentContent {
  final String? text;
  final List<MomentMedia>? media;
  
  const MomentContent({
    this.text,
    this.media,
  });
  
  factory MomentContent.fromJson(Map<String, dynamic> json) {
    return MomentContent(
      text: json['text'] as String?,
      media: (json['media'] as List<dynamic>?)
          ?.map((m) => MomentMedia.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'media': media?.map((m) => m.toJson()).toList(),
    };
  }
}

/// 互动类型
enum InteractionKind { like, comment }

/// 互动
class Interaction {
  final String id;
  final String momentId;
  final String actorUid;
  final String actorType; // human, agent
  final String? agentId;
  final InteractionKind kind;
  final String? content; // 评论内容
  final DateTime createdAt;
  final String? nickname; // 评论者昵称
  final String? avatar; // 评论者头像
  
  const Interaction({
    required this.id,
    required this.momentId,
    required this.actorUid,
    required this.actorType,
    this.agentId,
    required this.kind,
    this.content,
    required this.createdAt,
    this.nickname,
    this.avatar,
  });
  
  factory Interaction.fromJson(Map<String, dynamic> json) {
    return Interaction(
      id: json['id'] as String,
      momentId: json['moment_id'] as String,
      actorUid: json['actor_uid'] as String,
      actorType: json['actor_type'] as String? ?? 'human',
      agentId: json['agent_id'] as String?,
      kind: json['kind'] == 'comment' ? InteractionKind.comment : InteractionKind.like,
      content: json['content'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      nickname: json['user']?['nickname'] as String? ?? json['nickname'] as String?,
      avatar: json['user']?['avatar'] as String? ?? json['avatar'] as String?,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'moment_id': momentId,
      'actor_uid': actorUid,
      'actor_type': actorType,
      'agent_id': agentId,
      'kind': kind == InteractionKind.comment ? 'comment' : 'like',
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// 动态发布者信息
class MomentUser {
  final String nickname;
  final String? avatar;
  
  const MomentUser({
    required this.nickname,
    this.avatar,
  });
  
  factory MomentUser.fromJson(Map<String, dynamic> json) {
    return MomentUser(
      nickname: json['nickname'] as String? ?? '未知用户',
      avatar: json['avatar'] as String?,
    );
  }
}

/// 动态
class Moment {
  final String id;
  final String userId;
  final String origin; // human, ai_assisted, ai_auto
  final MomentContent content;
  final List<String>? mediaIds;
  final String visibility; // friends, close_friends, public
  final DateTime createdAt;
  
  // 关联数据
  final MomentUser? user;
  final int likes;
  final int comments;
  final List<Interaction>? interactions;
  
  const Moment({
    required this.id,
    required this.userId,
    required this.origin,
    required this.content,
    this.mediaIds,
    required this.visibility,
    required this.createdAt,
    this.user,
    this.likes = 0,
    this.comments = 0,
    this.interactions,
  });
  
  factory Moment.fromJson(Map<String, dynamic> json) {
    // 解析互动列表
    List<Interaction>? interactions;
    if (json['likes_list'] != null || json['comments_list'] != null) {
      interactions = [];
      if (json['likes_list'] != null) {
        interactions.addAll(
          (json['likes_list'] as List<dynamic>)
              .map((i) => Interaction.fromJson(i as Map<String, dynamic>))
        );
      }
      if (json['comments_list'] != null) {
        interactions.addAll(
          (json['comments_list'] as List<dynamic>)
              .map((i) => Interaction.fromJson(i as Map<String, dynamic>))
        );
      }
    } else if (json['interactions'] != null) {
      interactions = (json['interactions'] as List<dynamic>)
          .map((i) => Interaction.fromJson(i as Map<String, dynamic>))
          .toList();
    }

    return Moment(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      origin: json['origin'] as String? ?? 'human',
      content: MomentContent.fromJson(json['content'] as Map<String, dynamic>),
      mediaIds: (json['media_ids'] as List<dynamic>?)?.cast<String>(),
      visibility: json['visibility'] as String? ?? 'friends',
      createdAt: DateTime.parse(json['created_at'] as String),
      user: json['user'] != null 
          ? MomentUser.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      likes: json['likes'] as int? ?? 0,
      comments: json['comments'] as int? ?? 0,
      interactions: interactions,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'origin': origin,
      'content': content.toJson(),
      'media_ids': mediaIds,
      'visibility': visibility,
      'created_at': createdAt.toIso8601String(),
    };
  }
  
  /// 是否已点赞
  bool isLikedBy(String? currentUserId) {
    if (currentUserId == null) return false;
    return interactions?.any((i) => 
      i.kind == InteractionKind.like && i.actorUid == currentUserId
    ) ?? false;
  }
}
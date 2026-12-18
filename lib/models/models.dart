class UserModel {
  final int id;
  final String username;
  final String? email;
  final String? fullName;
  final String? bio;
  final String? avatarUrl;
  final String? coverUrl;
  final String? work;
  final String? education;
  final String? location;
  final String? hometown;
  final String? gender;
  final String? nationality;
  final String? city;
  final String? state;
  final String? country;
  final String? mobileNumber;
  final String? postalCode;
  final bool isPrivate;
  final String createdAt;

  const UserModel({
    required this.id,
    required this.username,
    this.email,
    this.fullName,
    this.bio,
    this.avatarUrl,
    this.coverUrl,
    this.work,
    this.education,
    this.location,
    this.hometown,
    this.gender,
    this.nationality,
    this.city,
    this.state,
    this.country,
    this.mobileNumber,
    this.postalCode,
    this.isPrivate = false,
    this.createdAt = '',
  });

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName! : username;

  String get initials {
    final base = displayName.trim();
    if (base.isEmpty) return 'U';
    final parts = base.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return base.substring(0, base.length >= 2 ? 2 : 1).toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      username: (json['username'] ?? '') as String,
      email: json['email'] as String?,
      fullName: json['full_name'] as String?,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      work: json['work'] as String?,
      education: json['education'] as String?,
      location: json['location'] as String?,
      hometown: json['hometown'] as String?,
      gender: json['gender'] as String?,
      nationality: json['nationality'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      country: json['country'] as String?,
      mobileNumber: json['mobile_number'] as String?,
      postalCode: json['postal_code'] as String?,
      isPrivate: (json['is_private'] ?? false) as bool,
      createdAt: (json['created_at'] ?? '') as String,
    );
  }
}

class StoryModel {
  final int id;
  final int userId;
  final String? authorUsername;
  final String mediaUrl;
  final String? caption;
  final bool isHighlighted;
  final String createdAt;

  const StoryModel({
    required this.id,
    required this.userId,
    this.authorUsername,
    required this.mediaUrl,
    this.caption,
    this.isHighlighted = false,
    this.createdAt = '',
  });

  bool get isVideo {
    final u = mediaUrl.toLowerCase();
    return u.endsWith('.mp4') || u.endsWith('.webm') || u.endsWith('.mov');
  }

  factory StoryModel.fromJson(Map<String, dynamic> json) {
    return StoryModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      authorUsername: json['author_username'] as String?,
      mediaUrl: (json['media_url'] ?? '') as String,
      caption: json['caption'] as String?,
      isHighlighted: (json['is_highlighted'] ?? false) as bool,
      createdAt: (json['created_at'] ?? '') as String,
    );
  }
}

class PostModel {
  final int id;
  final int userId;
  final String? caption;
  final String? mediaUrl;
  final String mediaType;
  final String visibility;
  final String createdAt;
  final UserModel? author;
  final int reactionsCount;
  final Map<String, int> reactionCounts;
  final String? myReaction;
  final int commentsCount;
  final int sharesCount;
  final bool isSaved;
  final PostModel? sharedPost;
  final int? pageId;
  final int? groupId;
  final String? pageName;
  final String? groupName;

  const PostModel({
    required this.id,
    required this.userId,
    this.caption,
    this.mediaUrl,
    this.mediaType = 'text',
    this.visibility = 'public',
    this.createdAt = '',
    this.author,
    this.reactionsCount = 0,
    this.reactionCounts = const {},
    this.myReaction,
    this.commentsCount = 0,
    this.sharesCount = 0,
    this.isSaved = false,
    this.sharedPost,
    this.pageId,
    this.groupId,
    this.pageName,
    this.groupName,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final rcRaw = (json['reaction_counts'] as Map<String, dynamic>?) ?? {};
    final rc = rcRaw.map((k, v) => MapEntry(k, (v as num).toInt()));
    return PostModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      caption: json['caption'] as String?,
      mediaUrl: json['media_url'] as String?,
      mediaType: (json['media_type'] ?? 'text') as String,
      visibility: (json['visibility'] ?? 'public') as String,
      createdAt: (json['created_at'] ?? '') as String,
      author: json['author'] != null
          ? UserModel.fromJson(json['author'] as Map<String, dynamic>)
          : null,
      reactionsCount: ((json['reactions_count'] ?? 0) as num).toInt(),
      reactionCounts: rc,
      myReaction: json['my_reaction'] as String?,
      commentsCount: ((json['comments_count'] ?? 0) as num).toInt(),
      sharesCount: ((json['shares_count'] ?? 0) as num).toInt(),
      isSaved: (json['is_saved'] ?? false) as bool,
      sharedPost: json['shared_post'] != null
          ? PostModel.fromJson(json['shared_post'] as Map<String, dynamic>)
          : null,
      pageId: json['page_id'] != null ? (json['page_id'] as num).toInt() : null,
      groupId:
          json['group_id'] != null ? (json['group_id'] as num).toInt() : null,
      pageName: json['page_name'] as String?,
      groupName: json['group_name'] as String?,
    );
  }
}

class CommentModel {
  final int id;
  final int postId;
  final int userId;
  final int? parentId;
  final String text;
  final String createdAt;
  final List<CommentModel> replies;

  const CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    this.parentId,
    required this.text,
    this.createdAt = '',
    this.replies = const [],
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final rawReplies = (json['replies'] as List<dynamic>?) ?? [];
    return CommentModel(
      id: (json['id'] as num).toInt(),
      postId: (json['post_id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      parentId:
          json['parent_id'] != null ? (json['parent_id'] as num).toInt() : null,
      text: (json['text'] ?? '') as String,
      createdAt: (json['created_at'] ?? '') as String,
      replies: rawReplies
          .map((r) => CommentModel.fromJson(r as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PageModel {
  final int id;
  final int ownerId;
  final String name;
  final String category;
  final String? description;
  final String? avatarUrl;
  final String? coverUrl;
  final int followersCount;
  final bool isFollowing;
  final String createdAt;

  const PageModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    this.description,
    this.avatarUrl,
    this.coverUrl,
    this.followersCount = 0,
    this.isFollowing = false,
    this.createdAt = '',
  });

  factory PageModel.fromJson(Map<String, dynamic> json) {
    return PageModel(
      id: (json['id'] as num).toInt(),
      ownerId: (json['owner_id'] as num).toInt(),
      name: (json['name'] ?? '') as String,
      category: (json['category'] ?? '') as String,
      description: json['description'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      followersCount: ((json['followers_count'] ?? 0) as num).toInt(),
      isFollowing: (json['is_following'] ?? false) as bool,
      createdAt: (json['created_at'] ?? '') as String,
    );
  }
}

class GroupModel {
  final int id;
  final int ownerId;
  final String name;
  final String? category;
  final String? description;
  final String? avatarUrl;
  final String? coverUrl;
  final bool isPrivate;
  final int membersCount;
  final bool isMember;
  final String createdAt;

  const GroupModel({
    required this.id,
    required this.ownerId,
    required this.name,
    this.category,
    this.description,
    this.avatarUrl,
    this.coverUrl,
    this.isPrivate = false,
    this.membersCount = 0,
    this.isMember = false,
    this.createdAt = '',
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id: (json['id'] as num).toInt(),
      ownerId: (json['owner_id'] as num).toInt(),
      name: (json['name'] ?? '') as String,
      category: json['category'] as String?,
      description: json['description'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      isPrivate: (json['is_private'] ?? false) as bool,
      membersCount: ((json['members_count'] ?? 0) as num).toInt(),
      isMember: (json['is_member'] ?? false) as bool,
      createdAt: (json['created_at'] ?? '') as String,
    );
  }
}

class UserBrief {
  final int id;
  final String username;
  final String? fullName;
  final String? avatarUrl;

  const UserBrief({
    required this.id,
    required this.username,
    this.fullName,
    this.avatarUrl,
  });

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName! : username;

  factory UserBrief.fromJson(Map<String, dynamic> json) {
    return UserBrief(
      id: (json['id'] as num).toInt(),
      username: (json['username'] ?? '') as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class UserProfileModel {
  final UserModel user;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final bool isFollowing;
  final String friendshipStatus;
  final List<StoryModel> highlights;
  final List<String> photos;

  const UserProfileModel({
    required this.user,
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
    this.isFollowing = false,
    this.friendshipStatus = 'none',
    this.highlights = const [],
    this.photos = const [],
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
      followersCount: ((json['followers_count'] ?? 0) as num).toInt(),
      followingCount: ((json['following_count'] ?? 0) as num).toInt(),
      postsCount: ((json['posts_count'] ?? 0) as num).toInt(),
      isFollowing: (json['is_following'] ?? false) as bool,
      friendshipStatus: (json['friendship_status'] ?? 'none') as String,
      highlights: ((json['highlights'] as List<dynamic>?) ?? [])
          .map((e) => StoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      photos: ((json['photos'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class NotificationModel {
  final int id;
  final String type;
  final String actorUsername;
  final String text;
  final bool isRead;
  final String createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.actorUsername,
    required this.text,
    this.isRead = false,
    this.createdAt = '',
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] as num).toInt(),
      type: (json['type'] ?? '') as String,
      actorUsername: (json['actor_username'] ?? '') as String,
      text: (json['text'] ?? '') as String,
      isRead: (json['is_read'] ?? false) as bool,
      createdAt: (json['created_at'] ?? '') as String,
    );
  }
}

class MessageModel {
  final int id;
  final int senderId;
  final int receiverId;
  final String text;
  final bool isRead;
  final String createdAt;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.text,
    this.isRead = false,
    this.createdAt = '',
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: (json['id'] as num).toInt(),
      senderId: (json['sender_id'] as num).toInt(),
      receiverId: (json['receiver_id'] as num).toInt(),
      text: (json['text'] ?? '') as String,
      isRead: (json['is_read'] ?? false) as bool,
      createdAt: (json['created_at'] ?? '') as String,
    );
  }
}

class ConversationModel {
  final int userId;
  final String username;
  final String? fullName;
  final String lastMessage;
  final String lastMessageAt;
  final int unreadCount;

  const ConversationModel({
    required this.userId,
    required this.username,
    this.fullName,
    required this.lastMessage,
    this.lastMessageAt = '',
    this.unreadCount = 0,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      userId: (json['user_id'] as num).toInt(),
      username: (json['username'] ?? '') as String,
      fullName: json['full_name'] as String?,
      lastMessage: (json['last_message'] ?? '') as String,
      lastMessageAt: (json['last_message_at'] ?? '') as String,
      unreadCount: ((json['unread_count'] ?? 0) as num).toInt(),
    );
  }
}

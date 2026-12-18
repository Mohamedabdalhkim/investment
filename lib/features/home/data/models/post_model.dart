import 'package:fikraty/core/constants/api_constants.dart';
import 'package:fikraty/core/utils/date_time_utils.dart';

import '../../domain/entities/post.dart';

class PostMediaModel extends PostMedia {
  const PostMediaModel({
    required super.id,
    required super.postId,
    required super.url,
    super.mediaType = MediaType.image,
    super.sortOrder = 0,
    super.fileName,
  });

  factory PostMediaModel.fromJson(
    Map<String, dynamic> json, {
    int? parentPostId,
  }) {
    final rawPostId = json['post_id'] ?? json['postId'] ?? parentPostId;
    if (rawPostId == null) {
      throw const FormatException('Missing required postId for PostMediaModel');
    }
    final postId = (rawPostId as num).toInt();
    final id = (json['id'] as num).toInt();

    // URL resolution
    final rawUrl =
        (json['url'] ?? json['storage_path'] ?? json['storagePath']) as String?;
    final fileId = json['fileId'] ?? json['file_id'];
    final String url;
    if (rawUrl != null &&
        (rawUrl.startsWith('http://') || rawUrl.startsWith('https://'))) {
      url = rawUrl;
    } else if (fileId != null) {
      url = '${ApiConstants.baseUrl}/api/media/$fileId';
    } else if (rawUrl != null && rawUrl.isNotEmpty) {
      url = rawUrl;
    } else {
      throw const FormatException('PostMediaModel requires url or fileId');
    }

    // Media type resolution
    MediaType mediaType = MediaType.image;
    final rawMediaType = json['media_type'] ?? json['mediaType'];
    if (rawMediaType is String && rawMediaType.isNotEmpty) {
      mediaType = MediaType.values.firstWhere(
        (e) => e.name.toLowerCase() == rawMediaType.toLowerCase(),
        orElse: () => MediaType.image,
      );
    } else {
      final mimeType = (json['mimeType'] ?? json['mime_type']) as String?;
      if (mimeType != null) {
        final lowerMime = mimeType.toLowerCase();
        if (lowerMime.startsWith('image/')) {
          mediaType = MediaType.image;
        } else if (lowerMime.startsWith('video/')) {
          mediaType = MediaType.demoVideo;
        } else if (lowerMime.contains('pdf') ||
            lowerMime.contains('document')) {
          mediaType = MediaType.businessDocument;
        }
      }
    }

    final sortOrder =
        ((json['sort_order'] ?? json['sortOrder']) as num?)?.toInt() ?? 0;
    final rawFileName =
        (json['originalName'] ??
                json['original_name'] ??
                json['fileName'] ??
                json['file_name'])
            as String?;
    final String? resolvedFileName =
        (rawFileName != null && rawFileName.isNotEmpty)
        ? rawFileName
        : (rawUrl != null && rawUrl.contains('/')
              ? rawUrl.split('/').last
              : null);

    return PostMediaModel(
      id: id,
      postId: postId,
      url: url,
      mediaType: mediaType,
      sortOrder: sortOrder,
      fileName: resolvedFileName,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'post_id': postId,
    'url': url,
    'media_type': mediaType.name,
    'sort_order': sortOrder,
    if (fileName != null) 'original_name': fileName,
  };

  factory PostMediaModel.fromEntity(PostMedia media) {
    return PostMediaModel(
      id: media.id,
      postId: media.postId,
      url: media.url,
      mediaType: media.mediaType,
      sortOrder: media.sortOrder,
      fileName: media.fileName,
    );
  }
}

class PollOptionModel extends PollOption {
  const PollOptionModel({
    required super.id,
    required super.pollId,
    required super.optionText,
    required super.voteCount,
    super.percentage = 0,
  });

  factory PollOptionModel.fromJson(
    Map<String, dynamic> json, {
    int? parentPollId,
  }) {
    final rawPollId = json['poll_id'] ?? json['pollId'] ?? parentPollId;
    if (rawPollId == null) {
      throw const FormatException(
        'Missing required pollId for PollOptionModel',
      );
    }
    final pollId = (rawPollId as num).toInt();
    final id = (json['id'] as num).toInt();
    final optionText =
        (json['option_text'] ?? json['optionText'] ?? '') as String;
    final voteCount =
        ((json['vote_count'] ?? json['voteCount']) as num?)?.toInt() ?? 0;
    final percentage =
        ((json['percentage'] ?? json['Percentage']) as num?)?.toDouble() ?? 0;

    return PollOptionModel(
      id: id,
      pollId: pollId,
      optionText: optionText,
      voteCount: voteCount,
      percentage: percentage,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'poll_id': pollId,
    'option_text': optionText,
    'vote_count': voteCount,
    'percentage': percentage,
  };

  factory PollOptionModel.fromEntity(PollOption option) {
    return PollOptionModel(
      id: option.id,
      pollId: option.pollId,
      optionText: option.optionText,
      voteCount: option.voteCount,
      percentage: option.percentage,
    );
  }
}

class PollModel extends Poll {
  const PollModel({
    required super.id,
    required super.postId,
    required super.question,
    super.expiresAt,
    required super.totalVotes,
    required super.options,
    super.userVotedOptionId,
    super.isExpired = false,
  });

  factory PollModel.fromJson(Map<String, dynamic> json, {int? parentPostId}) {
    final rawPostId = json['post_id'] ?? json['postId'] ?? parentPostId;
    if (rawPostId == null) {
      throw const FormatException('Missing required postId for PollModel');
    }
    final postId = (rawPostId as num).toInt();
    final id = ((json['id'] ?? json['pollId'] ?? json['poll_id']) as num)
        .toInt();
    final question = (json['question'] ?? '') as String;
    final rawExpiresAt = json['expires_at'] ?? json['expiresAt'];
    final expiresAt = rawExpiresAt != null
        ? DateTime.parse(rawExpiresAt as String)
        : null;
    final totalVotes =
        ((json['total_votes'] ?? json['totalVotes']) as num?)?.toInt() ?? 0;
    final userVotedOptionId =
        ((json['user_voted_option_id'] ?? json['userVotedOptionId']) as num?)
            ?.toInt();
    final isExpired =
        (json['is_expired'] ?? json['isExpired']) as bool? ?? false;

    final rawOptions = json['options'] as List<dynamic>? ?? [];
    final options = rawOptions
        .map(
          (e) => PollOptionModel.fromJson(
            e as Map<String, dynamic>,
            parentPollId: id,
          ),
        )
        .toList();

    return PollModel(
      id: id,
      postId: postId,
      question: question,
      expiresAt: expiresAt,
      totalVotes: totalVotes,
      options: options,
      userVotedOptionId: userVotedOptionId,
      isExpired: isExpired,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'post_id': postId,
    'question': question,
    'expires_at': expiresAt?.toIso8601String(),
    'total_votes': totalVotes,
    'options': options
        .map((e) => PollOptionModel.fromEntity(e).toJson())
        .toList(),
    'user_voted_option_id': userVotedOptionId,
    'is_expired': isExpired,
  };

  factory PollModel.fromEntity(Poll poll) {
    return PollModel(
      id: poll.id,
      postId: poll.postId,
      question: poll.question,
      expiresAt: poll.expiresAt,
      totalVotes: poll.totalVotes,
      options: poll.options,
      userVotedOptionId: poll.userVotedOptionId,
      isExpired: poll.isExpired,
    );
  }
}

class CommentModel extends Comment {
  const CommentModel({
    required super.id,
    required super.postId,
    required super.authorUserId,
    required super.authorName,
    required super.authorRole,
    required super.authorAvatar,
    super.authorFirmName,
    super.authorInvestorType,
    required super.content,
    super.likeCount = 0,
    super.isLiked = false,
    required super.createdAt,
    super.parentCommentId,
    super.replies = const [],
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final rawReplies = json['replies'] as List<dynamic>?;
    final repliesList = rawReplies != null
        ? rawReplies
              .whereType<Map<String, dynamic>>()
              .map((r) => CommentModel.fromJson(r))
              .toList()
        : const <CommentModel>[];

    return CommentModel(
      id: (json['id'] as num).toInt(),
      postId: ((json['post_id'] ?? json['postId']) as num).toInt(),
      authorUserId: ((json['author_user_id'] ?? json['authorUserId']) as num)
          .toInt(),
      authorName: (json['author_name'] ?? json['authorName'] ?? '') as String,
      authorRole:
          (json['author_role'] ?? json['authorRole'] ?? json['authorTitle'])
              as String? ??
          '',
      authorAvatar:
          (json['author_avatar'] ??
                  json['authorAvatar'] ??
                  json['authorAvatarUrl'])
              as String? ??
          '',
      authorFirmName:
          (json['author_firm_name'] ?? json['authorFirmName']) as String?,
      authorInvestorType:
          (json['author_investor_type'] ?? json['authorInvestorType'])
              as String?,
      content: (json['content'] ?? '') as String,
      likeCount:
          ((json['like_count'] ?? json['likeCount']) as num?)?.toInt() ?? 0,
      isLiked:
          (json['isLikedByCurrentUser'] ??
                  json['is_liked_by_current_user'] ??
                  json['is_liked'] ??
                  json['isLiked'])
              as bool? ??
          false,
      createdAt: parseApiDateTime(
        json['created_at'] ?? json['createdAt'],
        fieldName: 'comment createdAt',
      ),
      parentCommentId:
          (json['parent_comment_id'] ?? json['parentCommentId'] as num?)
              ?.toInt(),
      replies: repliesList,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'post_id': postId,
    'author_user_id': authorUserId,
    'author_name': authorName,
    'author_role': authorRole,
    'author_avatar': authorAvatar,
    'author_firm_name': authorFirmName,
    'author_investor_type': authorInvestorType,
    'content': content,
    'like_count': likeCount,
    'is_liked_by_current_user': isLiked,
    'created_at': createdAt.toIso8601String(),
    'parent_comment_id': parentCommentId,
    'replies': replies.map((r) => CommentModel.fromEntity(r).toJson()).toList(),
  };

  factory CommentModel.fromEntity(Comment comment) {
    return CommentModel(
      id: comment.id,
      postId: comment.postId,
      authorUserId: comment.authorUserId,
      authorName: comment.authorName,
      authorRole: comment.authorRole,
      authorAvatar: comment.authorAvatar,
      authorFirmName: comment.authorFirmName,
      authorInvestorType: comment.authorInvestorType,
      content: comment.content,
      likeCount: comment.likeCount,
      isLiked: comment.isLiked,
      createdAt: comment.createdAt,
      parentCommentId: comment.parentCommentId,
      replies: comment.replies,
    );
  }
}

class CommentLikeResultModel extends CommentLikeResult {
  const CommentLikeResultModel({
    required super.commentId,
    required super.likeCount,
    required super.isLikedByCurrentUser,
  });

  factory CommentLikeResultModel.fromJson(Map<String, dynamic> json) {
    final commentId = json['commentId'] ?? json['comment_id'];
    final likeCount = json['likeCount'] ?? json['like_count'];
    final isLikedByCurrentUser =
        json['isLikedByCurrentUser'] ?? json['is_liked_by_current_user'];

    if (commentId is! num ||
        likeCount is! num ||
        isLikedByCurrentUser is! bool) {
      throw const FormatException('Malformed comment-like response');
    }

    return CommentLikeResultModel(
      commentId: commentId.toInt(),
      likeCount: likeCount.toInt(),
      isLikedByCurrentUser: isLikedByCurrentUser,
    );
  }
}

class PostModel extends Post {
  const PostModel({
    required super.id,
    required super.authorUserId,
    required super.authorName,
    required super.authorRole,
    required super.authorAvatar,
    super.authorFirmName,
    super.authorInvestorType,
    super.isVerified = false,
    required super.postType,
    required super.content,
    super.tags = const [],
    super.media = const [],
    super.poll,
    super.likeCount = 0,
    super.commentCount = 0,
    super.shareCount = 0,
    super.isLiked = false,
    super.isBookmarked = false,
    required super.createdAt,
    super.comments = const [],
  });

  static PostType _parsePostType(dynamic raw) {
    if (raw == null) {
      throw const FormatException('Missing required postType');
    }
    if (raw is num) {
      final intVal = raw.toInt();
      switch (intVal) {
        case 1:
          return PostType.update;
        case 2:
          return PostType.milestone;
        case 3:
          return PostType.launch;
        case 4:
          return PostType.funding;
        case 5:
          return PostType.founderStory;
        case 6:
          return PostType.investorPost;
        case 7:
          return PostType.opportunity;
        case 8:
          return PostType.discussion;
        case 9:
          return PostType.question;
        case 10:
          return PostType.poll;
        default:
          throw FormatException(
            'Unknown backend PostType numeric value: $intVal',
          );
      }
    }
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      switch (normalized) {
        case '1':
        case 'update':
          return PostType.update;
        case '2':
        case 'milestone':
          return PostType.milestone;
        case '3':
        case 'launch':
          return PostType.launch;
        case '4':
        case 'funding':
        case 'fundingannouncement':
          return PostType.funding;
        case '5':
        case 'founderstory':
          return PostType.founderStory;
        case '6':
        case 'investorpost':
          return PostType.investorPost;
        case '7':
        case 'opportunity':
          return PostType.opportunity;
        case '8':
        case 'discussion':
          return PostType.discussion;
        case '9':
        case 'question':
          return PostType.question;
        case '10':
        case 'poll':
          return PostType.poll;
        case 'insight':
          return PostType.insight;
        default:
          throw FormatException('Unknown PostType string value: $raw');
      }
    }
    throw FormatException('Invalid PostType type: ${raw.runtimeType}');
  }

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num).toInt();
    return PostModel(
      id: id,
      authorUserId: ((json['author_user_id'] ?? json['authorUserId']) as num)
          .toInt(),
      authorName: (json['author_name'] ?? json['authorName'] ?? '') as String,
      authorRole:
          (json['author_role'] ?? json['authorRole'] ?? json['authorTitle'])
              as String? ??
          '',
      authorAvatar:
          (json['author_avatar'] ??
                  json['authorAvatar'] ??
                  json['authorAvatarUrl'])
              as String? ??
          '',
      authorFirmName:
          (json['author_firm_name'] ?? json['authorFirmName']) as String?,
      authorInvestorType:
          (json['author_investor_type'] ?? json['authorInvestorType'])
              as String?,
      isVerified: (json['is_verified'] ?? json['isVerified']) as bool? ?? false,
      postType: _parsePostType(json['post_type'] ?? json['postType']),
      content: (json['content'] ?? '') as String,
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
      media: (json['media'] as List<dynamic>? ?? [])
          .map(
            (e) => PostMediaModel.fromJson(
              e as Map<String, dynamic>,
              parentPostId: id,
            ),
          )
          .toList(),
      poll: json['poll'] != null
          ? PollModel.fromJson(
              json['poll'] as Map<String, dynamic>,
              parentPostId: id,
            )
          : null,
      likeCount:
          ((json['like_count'] ?? json['likeCount']) as num?)?.toInt() ?? 0,
      commentCount:
          ((json['comment_count'] ?? json['commentCount']) as num?)?.toInt() ??
          0,
      shareCount:
          ((json['share_count'] ?? json['shareCount']) as num?)?.toInt() ?? 0,
      isLiked: (json['is_liked'] ?? json['isLiked']) as bool? ?? false,
      isBookmarked:
          (json['is_bookmarked'] ?? json['isBookmarked'] ?? json['isSaved'])
              as bool? ??
          false,
      createdAt: parseApiDateTime(
        json['created_at'] ?? json['createdAt'],
        fieldName: 'post createdAt',
      ),
      comments: (json['comments'] as List<dynamic>? ?? [])
          .map((e) => CommentModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'author_user_id': authorUserId,
    'author_name': authorName,
    'author_role': authorRole,
    'author_avatar': authorAvatar,
    'author_firm_name': authorFirmName,
    'author_investor_type': authorInvestorType,
    'is_verified': isVerified,
    'post_type': postType.name,
    'content': content,
    'tags': tags,
    'media': media
        .map(
          (e) => e is PostMediaModel
              ? e.toJson()
              : PostMediaModel.fromEntity(e).toJson(),
        )
        .toList(),
    'poll': poll != null ? PollModel.fromEntity(poll!).toJson() : null,
    'like_count': likeCount,
    'comment_count': commentCount,
    'share_count': shareCount,
    'is_liked': isLiked,
    'is_bookmarked': isBookmarked,
    'created_at': createdAt.toIso8601String(),
    'comments': comments
        .map((e) => CommentModel.fromEntity(e).toJson())
        .toList(),
  };

  factory PostModel.fromEntity(Post post) {
    return PostModel(
      id: post.id,
      authorUserId: post.authorUserId,
      authorName: post.authorName,
      authorRole: post.authorRole,
      authorAvatar: post.authorAvatar,
      authorFirmName: post.authorFirmName,
      authorInvestorType: post.authorInvestorType,
      isVerified: post.isVerified,
      postType: post.postType,
      content: post.content,
      tags: post.tags,
      media: post.media,
      poll: post.poll,
      likeCount: post.likeCount,
      commentCount: post.commentCount,
      shareCount: post.shareCount,
      isLiked: post.isLiked,
      isBookmarked: post.isBookmarked,
      createdAt: post.createdAt,
      comments: post.comments,
    );
  }
}

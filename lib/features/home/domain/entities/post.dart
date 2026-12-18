import 'package:equatable/equatable.dart';

enum PostType {
  update,
  milestone,
  launch,
  funding,
  founderStory,
  insight,
  opportunity,
  discussion,
  question,
  poll,
  investorPost;

  String get displayName {
    switch (this) {
      case PostType.funding:
        return 'Funding';
      case PostType.insight:
      case PostType.founderStory:
        return 'Insight';
      case PostType.opportunity:
        return 'Opportunity';
      case PostType.milestone:
        return 'Milestone';
      case PostType.poll:
        return 'Poll';
      case PostType.launch:
        return 'Launch';
      case PostType.update:
        return 'Update';
      case PostType.discussion:
        return 'Discussion';
      case PostType.question:
        return 'Question';
      case PostType.investorPost:
        return 'Investor Post';
    }
  }
}

enum ContentStatus { draft, published, hidden, removed }

enum MediaType {
  logo,
  coverPhoto,
  image,
  pitchDeck,
  demoVideo,
  businessDocument,
}

class PostMedia extends Equatable {
  final int id;
  final int postId;
  final String url;
  final MediaType mediaType;
  final int sortOrder;
  final String? fileName;

  const PostMedia({
    required this.id,
    required this.postId,
    required this.url,
    this.mediaType = MediaType.image,
    this.sortOrder = 0,
    this.fileName,
  });

  @override
  List<Object?> get props => [id, postId, url, mediaType, sortOrder, fileName];
}

class PollOption extends Equatable {
  final int id;
  final int pollId;
  final String optionText;
  final int voteCount;
  final double percentage;

  const PollOption({
    required this.id,
    required this.pollId,
    required this.optionText,
    required this.voteCount,
    this.percentage = 0,
  });

  PollOption copyWith({int? voteCount, double? percentage}) {
    return PollOption(
      id: id,
      pollId: pollId,
      optionText: optionText,
      voteCount: voteCount ?? this.voteCount,
      percentage: percentage ?? this.percentage,
    );
  }

  @override
  List<Object?> get props => [id, pollId, optionText, voteCount, percentage];
}

class Poll extends Equatable {
  final int id;
  final int postId;
  final String question;
  final DateTime? expiresAt;
  final int totalVotes;
  final List<PollOption> options;
  final int? userVotedOptionId;
  final bool isExpired;

  const Poll({
    required this.id,
    required this.postId,
    required this.question,
    this.expiresAt,
    required this.totalVotes,
    required this.options,
    this.userVotedOptionId,
    this.isExpired = false,
  });

  Poll copyWith({
    DateTime? expiresAt,
    int? totalVotes,
    List<PollOption>? options,
    int? userVotedOptionId,
    bool? isExpired,
  }) {
    return Poll(
      id: id,
      postId: postId,
      question: question,
      expiresAt: expiresAt ?? this.expiresAt,
      totalVotes: totalVotes ?? this.totalVotes,
      options: options ?? this.options,
      userVotedOptionId: userVotedOptionId ?? this.userVotedOptionId,
      isExpired: isExpired ?? this.isExpired,
    );
  }

  @override
  List<Object?> get props => [
    id,
    postId,
    question,
    expiresAt,
    totalVotes,
    options,
    userVotedOptionId,
    isExpired,
  ];
}

class Comment extends Equatable {
  final int id;
  final int postId;
  final int authorUserId;
  final String authorName;
  final String authorRole;
  final String authorAvatar;
  final String? authorFirmName;
  final String? authorInvestorType;
  final String content;
  final int likeCount;
  final bool isLiked;
  final DateTime createdAt;
  final int? parentCommentId;
  final List<Comment> replies;

  const Comment({
    required this.id,
    required this.postId,
    required this.authorUserId,
    required this.authorName,
    required this.authorRole,
    required this.authorAvatar,
    this.authorFirmName,
    this.authorInvestorType,
    required this.content,
    this.likeCount = 0,
    this.isLiked = false,
    required this.createdAt,
    this.parentCommentId,
    this.replies = const [],
  });

  Comment copyWith({
    int? likeCount,
    bool? isLiked,
    String? content,
    String? authorFirmName,
    String? authorInvestorType,
    int? parentCommentId,
    List<Comment>? replies,
  }) {
    return Comment(
      id: id,
      postId: postId,
      authorUserId: authorUserId,
      authorName: authorName,
      authorRole: authorRole,
      authorAvatar: authorAvatar,
      authorFirmName: authorFirmName ?? this.authorFirmName,
      authorInvestorType: authorInvestorType ?? this.authorInvestorType,
      content: content ?? this.content,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt,
      parentCommentId: parentCommentId ?? this.parentCommentId,
      replies: replies ?? this.replies,
    );
  }

  @override
  List<Object?> get props => [
    id,
    postId,
    authorUserId,
    authorName,
    authorRole,
    authorAvatar,
    authorFirmName,
    authorInvestorType,
    content,
    likeCount,
    isLiked,
    createdAt,
    parentCommentId,
    replies,
  ];
}

class CommentLikeResult extends Equatable {
  final int commentId;
  final int likeCount;
  final bool isLikedByCurrentUser;

  const CommentLikeResult({
    required this.commentId,
    required this.likeCount,
    required this.isLikedByCurrentUser,
  });

  @override
  List<Object?> get props => [commentId, likeCount, isLikedByCurrentUser];
}

class Post extends Equatable {
  final int id;
  final int authorUserId;
  final String authorName;
  final String authorRole;
  final String authorAvatar;
  final String? authorFirmName;
  final String? authorInvestorType;
  final bool isVerified;
  final PostType postType;
  final String content;
  final List<String> tags;
  final List<PostMedia> media;
  final Poll? poll;
  final int likeCount;
  final int commentCount;
  final int shareCount;
  final bool isLiked;
  final bool isBookmarked;
  final DateTime createdAt;
  final List<Comment> comments;

  const Post({
    required this.id,
    required this.authorUserId,
    required this.authorName,
    required this.authorRole,
    required this.authorAvatar,
    this.authorFirmName,
    this.authorInvestorType,
    this.isVerified = false,
    required this.postType,
    required this.content,
    this.tags = const [],
    this.media = const [],
    this.poll,
    this.likeCount = 0,
    this.commentCount = 0,
    this.shareCount = 0,
    this.isLiked = false,
    this.isBookmarked = false,
    required this.createdAt,
    this.comments = const [],
  });

  Post copyWith({
    String? content,
    int? likeCount,
    int? commentCount,
    int? shareCount,
    bool? isLiked,
    bool? isBookmarked,
    Poll? poll,
    List<Comment>? comments,
    String? authorFirmName,
    String? authorInvestorType,
  }) {
    return Post(
      id: id,
      authorUserId: authorUserId,
      authorName: authorName,
      authorRole: authorRole,
      authorAvatar: authorAvatar,
      authorFirmName: authorFirmName ?? this.authorFirmName,
      authorInvestorType: authorInvestorType ?? this.authorInvestorType,
      isVerified: isVerified,
      postType: postType,
      content: content ?? this.content,
      tags: tags,
      media: media,
      poll: poll ?? this.poll,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      shareCount: shareCount ?? this.shareCount,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      createdAt: createdAt,
      comments: comments ?? this.comments,
    );
  }

  @override
  List<Object?> get props => [
    id,
    authorUserId,
    authorName,
    authorRole,
    authorAvatar,
    authorFirmName,
    authorInvestorType,
    isVerified,
    postType,
    content,
    tags,
    media,
    poll,
    likeCount,
    commentCount,
    shareCount,
    isLiked,
    isBookmarked,
    createdAt,
    comments,
  ];
}

class Story extends Equatable {
  final int id;
  final int authorUserId;
  final String name;
  final String avatarUrl;
  final String storyImageUrl;
  final String caption;
  final DateTime createdAt;
  final String? authorFirmName;
  final String? authorInvestorType;
  final bool isUserStory;
  final bool hasUnviewed;
  final int viewsCount;
  final List<String> slides;
  final List<int> slideIds;
  final List<bool> slideSeen;
  final List<String> slideCaptions;
  final List<int> slideStoryIds;
  final List<DateTime> slideCreatedAts;
  final List<int> slideViewsCounts;
  final bool isLiked;

  const Story({
    required this.id,
    this.authorUserId = 0,
    required this.name,
    required this.avatarUrl,
    required this.storyImageUrl,
    required this.caption,
    required this.createdAt,
    this.authorFirmName,
    this.authorInvestorType,
    this.isUserStory = false,
    this.hasUnviewed = true,
    this.viewsCount = 142,
    this.slides = const [],
    this.slideIds = const [],
    this.slideSeen = const [],
    this.slideCaptions = const [],
    this.slideStoryIds = const [],
    this.slideCreatedAts = const [],
    this.slideViewsCounts = const [],
    this.isLiked = false,
  });

  String getSlideCaption(int index) {
    if (slideCaptions.isNotEmpty &&
        index >= 0 &&
        index < slideCaptions.length) {
      return slideCaptions[index];
    }
    return caption;
  }

  int getSlideStoryId(int index) {
    if (slideStoryIds.isNotEmpty &&
        index >= 0 &&
        index < slideStoryIds.length) {
      return slideStoryIds[index];
    }
    return id;
  }

  int getSlideId(int index) {
    if (slideIds.isNotEmpty && index >= 0 && index < slideIds.length) {
      return slideIds[index];
    }
    return 0;
  }

  DateTime getSlideCreatedAt(int index) {
    if (slideCreatedAts.isNotEmpty &&
        index >= 0 &&
        index < slideCreatedAts.length) {
      return slideCreatedAts[index];
    }
    return createdAt;
  }

  int getSlideViewsCount(int index) {
    if (slideViewsCounts.isNotEmpty &&
        index >= 0 &&
        index < slideViewsCounts.length) {
      return slideViewsCounts[index];
    }
    return viewsCount;
  }

  Story copyWith({
    int? id,
    int? authorUserId,
    String? name,
    String? avatarUrl,
    String? storyImageUrl,
    String? caption,
    DateTime? createdAt,
    String? authorFirmName,
    String? authorInvestorType,
    bool? isUserStory,
    bool? hasUnviewed,
    int? viewsCount,
    List<String>? slides,
    List<int>? slideIds,
    List<bool>? slideSeen,
    List<String>? slideCaptions,
    List<int>? slideStoryIds,
    List<DateTime>? slideCreatedAts,
    List<int>? slideViewsCounts,
    bool? isLiked,
  }) {
    return Story(
      id: id ?? this.id,
      authorUserId: authorUserId ?? this.authorUserId,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      storyImageUrl: storyImageUrl ?? this.storyImageUrl,
      caption: caption ?? this.caption,
      createdAt: createdAt ?? this.createdAt,
      authorFirmName: authorFirmName ?? this.authorFirmName,
      authorInvestorType: authorInvestorType ?? this.authorInvestorType,
      isUserStory: isUserStory ?? this.isUserStory,
      hasUnviewed: hasUnviewed ?? this.hasUnviewed,
      viewsCount: viewsCount ?? this.viewsCount,
      slides: slides ?? this.slides,
      slideIds: slideIds ?? this.slideIds,
      slideSeen: slideSeen ?? this.slideSeen,
      slideCaptions: slideCaptions ?? this.slideCaptions,
      slideStoryIds: slideStoryIds ?? this.slideStoryIds,
      slideCreatedAts: slideCreatedAts ?? this.slideCreatedAts,
      slideViewsCounts: slideViewsCounts ?? this.slideViewsCounts,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  @override
  List<Object?> get props => [
    id,
    authorUserId,
    name,
    avatarUrl,
    storyImageUrl,
    caption,
    createdAt,
    authorFirmName,
    authorInvestorType,
    isUserStory,
    hasUnviewed,
    viewsCount,
    slides,
    slideIds,
    slideSeen,
    slideCaptions,
    slideStoryIds,
    slideCreatedAts,
    slideViewsCounts,
    isLiked,
  ];
}

class RecommendedInvestor extends Equatable {
  final int id;
  final String name;
  final String role;
  final String avatarUrl;
  final int matchPercentage;

  const RecommendedInvestor({
    required this.id,
    required this.name,
    required this.role,
    required this.avatarUrl,
    required this.matchPercentage,
  });

  @override
  List<Object?> get props => [id, name, role, avatarUrl, matchPercentage];
}

class RecommendedFounder extends Equatable {
  final int id;
  final String name;
  final String role;
  final String startupName;
  final String avatarUrl;
  final int matchPercentage;
  final String location;
  final String bio;
  final List<String> skills;
  final String lookingFor;

  const RecommendedFounder({
    required this.id,
    required this.name,
    required this.role,
    required this.startupName,
    required this.avatarUrl,
    required this.matchPercentage,
    this.location = 'Dubai, UAE',
    this.bio = '',
    this.skills = const [],
    this.lookingFor = '',
  });

  @override
  List<Object?> get props => [
    id,
    name,
    role,
    startupName,
    avatarUrl,
    matchPercentage,
    location,
    bio,
    skills,
    lookingFor,
  ];
}

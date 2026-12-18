import '../../domain/entities/post.dart';

class CreatePollRequestModel {
  final String question;
  final List<String> options;
  final DateTime? expiresAt;

  const CreatePollRequestModel({
    required this.question,
    required this.options,
    this.expiresAt,
  });

  Map<String, dynamic> toJson() => {
        'question': question.trim(),
        'options': options.map((o) => o.trim()).toList(),
        if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
      };
}

class CreatePostRequestModel {
  final String content;
  final PostType postType;
  final List<String> tags;
  final List<int> mediaFileIds;
  final CreatePollRequestModel? poll;

  const CreatePostRequestModel({
    required this.content,
    required this.postType,
    this.tags = const [],
    this.mediaFileIds = const [],
    this.poll,
  });

  /// Maps Flutter PostType enum to the backend ASP.NET Core PostType integer values (1-10).
  static int postTypeToInt(PostType type) {
    switch (type) {
      case PostType.update:
        return 1;
      case PostType.milestone:
        return 2;
      case PostType.launch:
        return 3;
      case PostType.funding:
        return 4;
      case PostType.founderStory:
      case PostType.insight:
        return 5;
      case PostType.investorPost:
        return 6;
      case PostType.opportunity:
        return 7;
      case PostType.discussion:
        return 8;
      case PostType.question:
        return 9;
      case PostType.poll:
        return 10;
    }
  }

  Map<String, dynamic> toJson() => {
        'content': content.trim(),
        'postType': postTypeToInt(postType),
        'tags': tags
            .map((t) => t.trim().replaceAll(RegExp(r'^#+'), '').trim())
            .where((t) => t.isNotEmpty)
            .toList(),
        'mediaFileIds': mediaFileIds,
        if (poll != null) 'poll': poll!.toJson(),
      };
}

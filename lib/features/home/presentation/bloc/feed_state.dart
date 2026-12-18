import 'package:equatable/equatable.dart';
import '../../data/models/story_model.dart';
import '../../domain/entities/feed_mode.dart';
import '../../domain/entities/post.dart';

abstract class FeedState extends Equatable {
  const FeedState();

  @override
  List<Object?> get props => [];
}

class FeedInitialState extends FeedState {}

class FeedLoadingState extends FeedState {}

class FeedLoadedState extends FeedState {
  final List<Post> posts;
  final List<Story> stories;
  final List<RecommendedInvestor> recommendedInvestors;
  final List<RecommendedFounder> recommendedFounders;
  final String selectedTag;
  final FeedMode currentMode;
  final bool isCreatingPost;
  final bool isPublishingStory;
  final String? actionFeedbackMessage;
  final Map<int, bool> loadingCommentsPostIds;
  final Map<int, String?> commentsErrors;
  final Map<int, List<StoryViewerModel>> storyViewers;
  final Map<int, bool> loadingStoryViewers;
  final Set<int> votingPollPostIds;

  const FeedLoadedState({
    required this.posts,
    required this.stories,
    required this.recommendedInvestors,
    this.recommendedFounders = const [],
    this.selectedTag = 'All',
    this.currentMode = FeedMode.general,
    this.isCreatingPost = false,
    this.isPublishingStory = false,
    this.actionFeedbackMessage,
    this.loadingCommentsPostIds = const {},
    this.commentsErrors = const {},
    this.storyViewers = const {},
    this.loadingStoryViewers = const {},
    this.votingPollPostIds = const {},
  });

  FeedLoadedState copyWith({
    List<Post>? posts,
    List<Story>? stories,
    List<RecommendedInvestor>? recommendedInvestors,
    List<RecommendedFounder>? recommendedFounders,
    String? selectedTag,
    FeedMode? currentMode,
    bool? isCreatingPost,
    bool? isPublishingStory,
    String? actionFeedbackMessage,
    Map<int, bool>? loadingCommentsPostIds,
    Map<int, String?>? commentsErrors,
    Map<int, List<StoryViewerModel>>? storyViewers,
    Map<int, bool>? loadingStoryViewers,
    Set<int>? votingPollPostIds,
  }) {
    return FeedLoadedState(
      posts: posts ?? this.posts,
      stories: stories ?? this.stories,
      recommendedInvestors:
          recommendedInvestors ?? this.recommendedInvestors,
      recommendedFounders:
          recommendedFounders ?? this.recommendedFounders,
      selectedTag: selectedTag ?? this.selectedTag,
      currentMode: currentMode ?? this.currentMode,
      isCreatingPost: isCreatingPost ?? this.isCreatingPost,
      isPublishingStory: isPublishingStory ?? this.isPublishingStory,
      actionFeedbackMessage: actionFeedbackMessage,
      loadingCommentsPostIds:
          loadingCommentsPostIds ?? this.loadingCommentsPostIds,
      commentsErrors: commentsErrors ?? this.commentsErrors,
      storyViewers: storyViewers ?? this.storyViewers,
      loadingStoryViewers:
          loadingStoryViewers ?? this.loadingStoryViewers,
      votingPollPostIds: votingPollPostIds ?? this.votingPollPostIds,
    );
  }

  @override
  List<Object?> get props => [
        posts,
        stories,
        recommendedInvestors,
        recommendedFounders,
        selectedTag,
        currentMode,
        isCreatingPost,
        isPublishingStory,
        actionFeedbackMessage,
        loadingCommentsPostIds,
        commentsErrors,
        storyViewers,
        loadingStoryViewers,
        votingPollPostIds,
      ];
}

class FeedEmptyState extends FeedState {
  final String message;
  final List<Story> stories;
  final FeedMode currentMode;

  const FeedEmptyState({
    this.message = 'No startup posts found for this filter.',
    this.stories = const [],
    this.currentMode = FeedMode.general,
  });

  @override
  List<Object?> get props => [message, stories, currentMode];
}

class FeedErrorState extends FeedState {
  final String errorMessage;

  const FeedErrorState(this.errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/story_model.dart';
import '../../domain/entities/feed_mode.dart';
import '../../domain/entities/comment_tree.dart';
import '../../domain/entities/post.dart';
import '../../domain/entities/post_author_profile.dart';
import '../../domain/repositories/feed_repository.dart';
import 'feed_event.dart';
import 'feed_state.dart';

class FeedBloc extends Bloc<FeedEvent, FeedState> {
  final FeedRepository feedRepository;

  Future<PostAuthorProfile> getPostAuthorProfile(int userId) =>
      feedRepository.getPostAuthorProfile(userId);

  final Set<int> _pendingLikePostIds = {};
  final Set<int> _pendingSavePostIds = {};
  final Set<int> _pendingCommentPostIds = {};
  final Set<int> _pendingUpdatePostIds = {};
  final Set<int> _pendingDeletePostIds = {};
  final Set<int> _pendingCommentLikeIds = {};
  final Set<int> _pendingUpdateCommentIds = {};
  final Set<int> _pendingDeleteCommentIds = {};
  final Set<int> _pendingPollPostIds = {};
  final Set<int> _pendingSeenSlideIds = {};
  int _loadGeneration = 0;
  int _accountEpoch = 0;
  FeedMode _currentMode = FeedMode.general;

  FeedBloc({required this.feedRepository}) : super(FeedInitialState()) {
    on<LoadFeedEvent>(_onLoadFeed);
    on<SwitchFeedModeEvent>(_onSwitchFeedMode);
    on<ResetFeedEvent>(_onResetFeed);
    on<SelectTagEvent>(_onSelectTag);
    on<ToggleLikeEvent>(_onToggleLike);
    on<ToggleBookmarkEvent>(_onToggleBookmark);
    on<VotePollEvent>(_onVotePoll);
    on<CreatePostEvent>(_onCreatePost);
    on<UpdatePostEvent>(_onUpdatePost);
    on<DeletePostEvent>(_onDeletePost);
    on<LoadCommentsEvent>(_onLoadComments);
    on<AddCommentEvent>(_onAddComment);
    on<ToggleCommentLikeEvent>(_onToggleCommentLike);
    on<AddStoryEvent>(_onAddStory);
    on<MarkStoryAsViewedEvent>(_onMarkStoryAsViewed);
    on<MarkStorySlideSeenEvent>(_onMarkStorySlideSeen);
    on<ToggleStoryLikeEvent>(_onToggleStoryLike);
    on<DeleteStoryEvent>(_onDeleteStory);
    on<LoadStoryViewersEvent>(_onLoadStoryViewers);
    on<UpdateCommentEvent>(_onUpdateComment);
    on<DeleteCommentEvent>(_onDeleteComment);
  }

  void _onResetFeed(ResetFeedEvent event, Emitter<FeedState> emit) {
    _loadGeneration++;
    _accountEpoch++;
    _pendingSeenSlideIds.clear();
    _currentMode = FeedMode.general;
    feedRepository.clearCache();
    emit(FeedInitialState());
  }

  Future<void> _onLoadFeed(LoadFeedEvent event, Emitter<FeedState> emit) async {
    final mode = event.mode ?? _currentMode;
    final isPaginationPage = event.pageNumber > 1;
    final initialState = state;
    final canAppendPage =
        isPaginationPage &&
        (event.mode == null || event.mode == _currentMode) &&
        initialState is FeedLoadedState &&
        initialState.currentMode == mode &&
        (event.selectedTag == null ||
            event.selectedTag == initialState.selectedTag);
    if (event.pageNumber > 1 && !canAppendPage) return;

    final currentGeneration = isPaginationPage
        ? _loadGeneration
        : ++_loadGeneration;
    _currentMode = mode;

    if (!event.isRefresh && !isPaginationPage) {
      emit(FeedLoadingState());
    }

    try {
      final FeedLoadedState? previousLoadedState = canAppendPage
          ? initialState as FeedLoadedState
          : null;
      final stories =
          previousLoadedState?.stories ??
          await feedRepository.getStories(
            mode: mode,
            forceRefresh: event.isRefresh,
          );
      final recommended =
          previousLoadedState?.recommendedInvestors ??
          await feedRepository.getRecommendedInvestors();
      final recommendedFounders =
          previousLoadedState?.recommendedFounders ??
          await feedRepository.getRecommendedFounders();
      final selectedTag =
          event.selectedTag ?? (previousLoadedState?.selectedTag ?? 'All');
      final tag = selectedTag == 'All' ? null : selectedTag;
      final fetchedPosts = await feedRepository.getFeed(
        mode: mode,
        tag: tag,
        pageNumber: event.pageNumber,
        forceRefresh: event.isRefresh,
      );

      // Discard stale in-flight responses if a reset occurred or a newer load request arrived
      if (currentGeneration != _loadGeneration || mode != _currentMode) return;

      final latestLoadedState =
          state is FeedLoadedState &&
              (state as FeedLoadedState).currentMode == mode &&
              (state as FeedLoadedState).selectedTag == selectedTag
          ? state as FeedLoadedState
          : null;
      final posts = isPaginationPage && latestLoadedState != null
          ? _appendUniquePosts(latestLoadedState.posts, fetchedPosts)
          : fetchedPosts;

      emit(
        FeedLoadedState(
          posts: posts,
          stories: stories,
          recommendedInvestors: recommended,
          recommendedFounders: recommendedFounders,
          selectedTag: selectedTag,
          currentMode: mode,
        ),
      );
    } catch (e) {
      if (currentGeneration != _loadGeneration) return;
      if ((isPaginationPage || event.isRefresh) && state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final action = isPaginationPage ? 'load more posts' : 'refresh feed';
        emit(
          latestState.copyWith(
            actionFeedbackMessage: 'Failed to $action: ${e.toString()}',
          ),
        );
      } else {
        emit(FeedErrorState(e.toString()));
      }
    }
  }

  List<Post> _appendUniquePosts(List<Post> existing, List<Post> incoming) {
    final postIds = existing.map((post) => post.id).toSet();
    return [...existing, ...incoming.where((post) => postIds.add(post.id))];
  }

  Future<void> _onSwitchFeedMode(
    SwitchFeedModeEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (event.mode == _currentMode && state is! FeedInitialState) return;

    final currentGeneration = ++_loadGeneration;
    _currentMode = event.mode;

    try {
      // Keep recommendation data while refreshing stories for the selected mode.
      final List<RecommendedInvestor> currentInvestors;
      final List<RecommendedFounder> currentFounders;
      final String currentTag;

      if (state is FeedLoadedState) {
        final s = state as FeedLoadedState;
        currentInvestors = s.recommendedInvestors;
        currentFounders = s.recommendedFounders;
        currentTag = s.selectedTag;
      } else {
        currentInvestors = await feedRepository.getRecommendedInvestors();
        currentFounders = await feedRepository.getRecommendedFounders();
        currentTag = 'All';
      }

      if (currentGeneration != _loadGeneration) return;
      final tag = currentTag == 'All' ? null : currentTag;
      final stories = await feedRepository.getStories(mode: event.mode);
      if (currentGeneration != _loadGeneration) return;
      final posts = await feedRepository.getFeed(
        mode: event.mode,
        tag: tag,
        pageNumber: 1,
      );

      // Discard stale in-flight responses if a reset occurred or a newer switch request arrived
      if (currentGeneration != _loadGeneration) return;

      emit(
        FeedLoadedState(
          posts: posts,
          stories: stories,
          recommendedInvestors: currentInvestors,
          recommendedFounders: currentFounders,
          selectedTag: currentTag,
          currentMode: event.mode,
        ),
      );
    } catch (e) {
      if (currentGeneration != _loadGeneration) return;
      emit(FeedErrorState(e.toString()));
    }
  }

  Future<void> _onSelectTag(
    SelectTagEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState && state is! FeedEmptyState) return;
    final currentGeneration = ++_loadGeneration;

    final currentMode = state is FeedLoadedState
        ? (state as FeedLoadedState).currentMode
        : (state is FeedEmptyState
              ? (state as FeedEmptyState).currentMode
              : _currentMode);

    final currentStories = state is FeedLoadedState
        ? (state as FeedLoadedState).stories
        : (state as FeedEmptyState).stories;

    final currentInvestors = state is FeedLoadedState
        ? (state as FeedLoadedState).recommendedInvestors
        : await feedRepository.getRecommendedInvestors();
    final currentFounders = state is FeedLoadedState
        ? (state as FeedLoadedState).recommendedFounders
        : await feedRepository.getRecommendedFounders();

    try {
      final tag = event.tag == 'All' ? null : event.tag;
      final posts = await feedRepository.getFeed(mode: currentMode, tag: tag);

      if (currentGeneration != _loadGeneration) return;

      emit(
        FeedLoadedState(
          posts: posts,
          stories: currentStories,
          recommendedInvestors: currentInvestors,
          recommendedFounders: currentFounders,
          selectedTag: event.tag,
          currentMode: currentMode,
        ),
      );
    } catch (e) {
      if (currentGeneration != _loadGeneration) return;
      emit(FeedErrorState(e.toString()));
    }
  }

  Future<void> _onToggleLike(
    ToggleLikeEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingLikePostIds.contains(event.postId)) return;
    _pendingLikePostIds.add(event.postId);

    final currentState = state as FeedLoadedState;
    final postIndex = currentState.posts.indexWhere(
      (p) => p.id == event.postId,
    );
    if (postIndex == -1) {
      _pendingLikePostIds.remove(event.postId);
      return;
    }

    final originalPost = currentState.posts[postIndex];

    // Optimistic update: toggle like and adjust count immediately
    final optimisticIsLiked = !originalPost.isLiked;
    final optimisticLikeCount = optimisticIsLiked
        ? originalPost.likeCount + 1
        : (originalPost.likeCount - 1).clamp(0, 999999);
    final optimisticPost = originalPost.copyWith(
      isLiked: optimisticIsLiked,
      likeCount: optimisticLikeCount,
    );

    final optimisticPosts = List<Post>.from(currentState.posts);
    optimisticPosts[postIndex] = optimisticPost;
    emit(currentState.copyWith(posts: optimisticPosts));

    try {
      final updatedPost = await feedRepository.toggleLike(event.postId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.posts.indexWhere(
          (p) => p.id == event.postId,
        );
        if (currentIdx != -1) {
          final confirmedPosts = List<Post>.from(latestState.posts);
          confirmedPosts[currentIdx] = latestState.posts[currentIdx].copyWith(
            isLiked: updatedPost.isLiked,
            likeCount: updatedPost.likeCount,
          );
          emit(latestState.copyWith(posts: confirmedPosts));
        }
      }
    } catch (error) {
      // Revert optimistic update on failure and report error
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.posts.indexWhere(
          (p) => p.id == event.postId,
        );
        if (currentIdx != -1) {
          final revertedPosts = List<Post>.from(latestState.posts);
          revertedPosts[currentIdx] = originalPost;
          emit(
            latestState.copyWith(
              posts: revertedPosts,
              actionFeedbackMessage:
                  'Failed to update like: ${error.toString()}',
            ),
          );
        }
      }
    } finally {
      _pendingLikePostIds.remove(event.postId);
    }
  }

  Future<void> _onToggleBookmark(
    ToggleBookmarkEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingSavePostIds.contains(event.postId)) return;
    _pendingSavePostIds.add(event.postId);

    final currentState = state as FeedLoadedState;
    final postIndex = currentState.posts.indexWhere(
      (p) => p.id == event.postId,
    );
    if (postIndex == -1) {
      _pendingSavePostIds.remove(event.postId);
      return;
    }

    final originalPost = currentState.posts[postIndex];

    // Optimistic update: toggle bookmark immediately
    final optimisticIsBookmarked = !originalPost.isBookmarked;
    final optimisticPost = originalPost.copyWith(
      isBookmarked: optimisticIsBookmarked,
    );

    final optimisticPosts = List<Post>.from(currentState.posts);
    optimisticPosts[postIndex] = optimisticPost;
    emit(currentState.copyWith(posts: optimisticPosts));

    try {
      final updatedPost = await feedRepository.toggleBookmark(event.postId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.posts.indexWhere(
          (p) => p.id == event.postId,
        );
        if (currentIdx != -1) {
          final confirmedPosts = List<Post>.from(latestState.posts);
          confirmedPosts[currentIdx] = latestState.posts[currentIdx].copyWith(
            isBookmarked: updatedPost.isBookmarked,
          );
          emit(
            latestState.copyWith(
              posts: confirmedPosts,
              actionFeedbackMessage: updatedPost.isBookmarked
                  ? 'Post saved to bookmarks'
                  : 'Post removed from bookmarks',
            ),
          );
        }
      }
    } catch (error) {
      // Revert optimistic update on failure and report error
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.posts.indexWhere(
          (p) => p.id == event.postId,
        );
        if (currentIdx != -1) {
          final revertedPosts = List<Post>.from(latestState.posts);
          revertedPosts[currentIdx] = originalPost;
          emit(
            latestState.copyWith(
              posts: revertedPosts,
              actionFeedbackMessage:
                  'Failed to save bookmark: ${error.toString()}',
            ),
          );
        }
      }
    } finally {
      _pendingSavePostIds.remove(event.postId);
    }
  }

  Future<void> _onVotePoll(VotePollEvent event, Emitter<FeedState> emit) async {
    if (state is! FeedLoadedState ||
        _pendingPollPostIds.contains(event.postId)) {
      return;
    }

    final initialState = state as FeedLoadedState;
    final matchingPosts = initialState.posts.where(
      (post) => post.id == event.postId,
    );
    final initialPost = matchingPosts.isEmpty ? null : matchingPosts.first;
    if (initialPost?.poll?.userVotedOptionId != null ||
        initialPost?.poll?.isExpired == true) {
      return;
    }

    final loadGeneration = _loadGeneration;
    _pendingPollPostIds.add(event.postId);
    emit(
      initialState.copyWith(
        votingPollPostIds: {...initialState.votingPollPostIds, event.postId},
        actionFeedbackMessage: null,
      ),
    );
    try {
      final updatedPost = await feedRepository.votePoll(
        event.postId,
        event.pollOptionId,
      );
      final updatedPoll = updatedPost.poll;
      if (updatedPoll == null) {
        throw StateError('The vote response did not contain poll results.');
      }

      _pendingPollPostIds.remove(event.postId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final votingPostIds = Set<int>.from(latestState.votingPollPostIds)
          ..remove(event.postId);
        final updatedPosts = loadGeneration == _loadGeneration
            ? latestState.posts
                  .map(
                    (post) => post.id == event.postId
                        ? post.copyWith(poll: updatedPoll)
                        : post,
                  )
                  .toList()
            : latestState.posts;
        emit(
          latestState.copyWith(
            posts: updatedPosts,
            votingPollPostIds: votingPostIds,
            actionFeedbackMessage: 'Your vote has been recorded!',
          ),
        );
      }
    } catch (error) {
      _pendingPollPostIds.remove(event.postId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final votingPostIds = Set<int>.from(latestState.votingPollPostIds)
          ..remove(event.postId);
        emit(
          latestState.copyWith(
            votingPollPostIds: votingPostIds,
            actionFeedbackMessage: 'Failed to submit vote: $error',
          ),
        );
      }
    }
  }

  Future<void> _onCreatePost(
    CreatePostEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is FeedLoadedState) {
      final currentState = state as FeedLoadedState;
      if (currentState.isCreatingPost) return;

      emit(
        currentState.copyWith(
          isCreatingPost: true,
          actionFeedbackMessage: null,
        ),
      );

      try {
        final createdPost = await feedRepository.createPost(
          content: event.content,
          postType: event.postType,
          tags: event.tags,
          mediaUrls: event.mediaUrls,
          mediaBytes: event.mediaBytes,
          mediaNames: event.mediaNames,
          pollQuestion: event.pollQuestion,
          pollOptions: event.pollOptions,
        );

        final updatedPosts = [createdPost, ...currentState.posts];
        emit(
          currentState.copyWith(
            posts: updatedPosts,
            isCreatingPost: false,
            actionFeedbackMessage: 'Post published successfully!',
          ),
        );
      } catch (e) {
        emit(
          currentState.copyWith(
            isCreatingPost: false,
            actionFeedbackMessage: e.toString(),
          ),
        );
      }
    } else if (state is FeedEmptyState) {
      final emptyState = state as FeedEmptyState;
      final loadedState = FeedLoadedState(
        posts: const [],
        stories: emptyState.stories,
        recommendedInvestors: const [],
        recommendedFounders: const [],
        selectedTag: 'All',
        currentMode: emptyState.currentMode,
        isCreatingPost: true,
      );
      emit(loadedState);

      try {
        final createdPost = await feedRepository.createPost(
          content: event.content,
          postType: event.postType,
          tags: event.tags,
          mediaUrls: event.mediaUrls,
          mediaBytes: event.mediaBytes,
          mediaNames: event.mediaNames,
          pollQuestion: event.pollQuestion,
          pollOptions: event.pollOptions,
        );

        emit(
          loadedState.copyWith(
            posts: [createdPost],
            isCreatingPost: false,
            actionFeedbackMessage: 'Post published successfully!',
          ),
        );
      } catch (e) {
        emit(
          loadedState.copyWith(
            isCreatingPost: false,
            actionFeedbackMessage: e.toString(),
          ),
        );
      }
    }
  }

  Future<void> _onUpdatePost(
    UpdatePostEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingUpdatePostIds.contains(event.postId)) return;
    _pendingUpdatePostIds.add(event.postId);

    final currentState = state as FeedLoadedState;
    final postIndex = currentState.posts.indexWhere(
      (p) => p.id == event.postId,
    );
    if (postIndex == -1) {
      _pendingUpdatePostIds.remove(event.postId);
      event.completer?.completeError(Exception('Post not found in feed'));
      return;
    }

    try {
      final updatedPost = await feedRepository.updatePost(
        postId: event.postId,
        content: event.content,
      );

      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.posts.indexWhere(
          (p) => p.id == event.postId,
        );
        if (currentIdx != -1) {
          final updatedPosts = List<Post>.from(latestState.posts);
          updatedPosts[currentIdx] = latestState.posts[currentIdx].copyWith(
            content: updatedPost.content,
          );
          emit(
            latestState.copyWith(
              posts: updatedPosts,
              actionFeedbackMessage: 'Post updated successfully!',
            ),
          );
        }
      }
      event.completer?.complete(updatedPost);
    } catch (e) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        emit(
          latestState.copyWith(
            actionFeedbackMessage: 'Failed to update post: ${e.toString()}',
          ),
        );
      }
      event.completer?.completeError(e);
    } finally {
      _pendingUpdatePostIds.remove(event.postId);
    }
  }

  Future<void> _onDeletePost(
    DeletePostEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingDeletePostIds.contains(event.postId)) return;
    _pendingDeletePostIds.add(event.postId);

    final currentState = state as FeedLoadedState;
    final postIndex = currentState.posts.indexWhere(
      (p) => p.id == event.postId,
    );
    if (postIndex == -1) {
      _pendingDeletePostIds.remove(event.postId);
      event.completer?.complete();
      return;
    }

    try {
      await feedRepository.deletePost(event.postId);

      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final remainingPosts = latestState.posts
            .where((p) => p.id != event.postId)
            .toList();

        emit(
          latestState.copyWith(
            posts: remainingPosts,
            actionFeedbackMessage: 'Post deleted successfully.',
          ),
        );
      }
      event.completer?.complete();
    } catch (e) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        emit(
          latestState.copyWith(
            actionFeedbackMessage: 'Failed to delete post: ${e.toString()}',
          ),
        );
      }
      event.completer?.completeError(e);
    } finally {
      _pendingDeletePostIds.remove(event.postId);
    }
  }

  Future<void> _onLoadComments(
    LoadCommentsEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    final currentState = state as FeedLoadedState;

    final newLoading = Map<int, bool>.from(currentState.loadingCommentsPostIds);
    newLoading[event.postId] = true;
    final newErrors = Map<int, String?>.from(currentState.commentsErrors);
    newErrors.remove(event.postId);

    emit(
      currentState.copyWith(
        loadingCommentsPostIds: newLoading,
        commentsErrors: newErrors,
      ),
    );

    try {
      final comments = await feedRepository.getComments(
        event.postId,
        pageNumber: event.pageNumber,
        pageSize: event.pageSize,
      );

      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final updatedPosts = latestState.posts.map((p) {
          if (p.id == event.postId) {
            return p.copyWith(comments: comments);
          }
          return p;
        }).toList();

        final updatedLoading = Map<int, bool>.from(
          latestState.loadingCommentsPostIds,
        );
        updatedLoading.remove(event.postId);

        emit(
          latestState.copyWith(
            posts: updatedPosts,
            loadingCommentsPostIds: updatedLoading,
          ),
        );
      }
    } catch (error) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final updatedLoading = Map<int, bool>.from(
          latestState.loadingCommentsPostIds,
        );
        updatedLoading.remove(event.postId);

        final updatedErrors = Map<int, String?>.from(
          latestState.commentsErrors,
        );
        updatedErrors[event.postId] = error.toString();

        emit(
          latestState.copyWith(
            loadingCommentsPostIds: updatedLoading,
            commentsErrors: updatedErrors,
          ),
        );
      }
    }
  }

  Future<void> _onAddComment(
    AddCommentEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingCommentPostIds.contains(event.postId)) return;
    _pendingCommentPostIds.add(event.postId);

    try {
      final newComment = await feedRepository.addComment(
        postId: event.postId,
        content: event.content,
        parentCommentId: event.parentCommentId,
      );

      var needsCommentRefresh = false;
      var wasAlreadyPresent = false;
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final updatedPosts = latestState.posts.map((p) {
          if (p.id == event.postId) {
            final responseMatchesParent =
                event.parentCommentId == null ||
                newComment.parentCommentId == event.parentCommentId;
            final insertion = responseMatchesParent
                ? insertCommentIntoTree(p.comments, newComment)
                : CommentTreeInsertionResult(
                    comments: p.comments,
                    parentFound: false,
                    inserted: false,
                    alreadyPresent: containsCommentId(
                      p.comments,
                      newComment.id,
                    ),
                  );
            wasAlreadyPresent = insertion.alreadyPresent;
            needsCommentRefresh =
                event.parentCommentId != null &&
                (!responseMatchesParent || !insertion.parentFound);
            return p.copyWith(
              comments: insertion.comments,
              commentCount: p.commentCount + (wasAlreadyPresent ? 0 : 1),
            );
          }
          return p;
        }).toList();

        if (!needsCommentRefresh) {
          emit(
            latestState.copyWith(
              posts: updatedPosts,
              actionFeedbackMessage: event.parentCommentId != null
                  ? 'Reply added'
                  : 'Comment added',
            ),
          );
        } else {
          emit(latestState.copyWith(posts: updatedPosts));
        }
      }

      if (needsCommentRefresh) {
        try {
          final refreshedComments = await feedRepository.getComments(
            event.postId,
          );
          if (state is FeedLoadedState) {
            final latestState = state as FeedLoadedState;
            final updatedPosts = latestState.posts.map((post) {
              return post.id == event.postId
                  ? post.copyWith(comments: refreshedComments)
                  : post;
            }).toList();
            emit(
              latestState.copyWith(
                posts: updatedPosts,
                actionFeedbackMessage: 'Reply added',
              ),
            );
          }
        } catch (refreshError) {
          if (state is FeedLoadedState) {
            emit(
              (state as FeedLoadedState).copyWith(
                actionFeedbackMessage:
                    'Reply was sent, but comments could not be refreshed: $refreshError',
              ),
            );
          }
        }
      }
    } catch (error) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        emit(
          latestState.copyWith(
            actionFeedbackMessage: 'Failed to add comment: ${error.toString()}',
          ),
        );
      }
    } finally {
      _pendingCommentPostIds.remove(event.postId);
    }
  }

  Future<void> _onToggleCommentLike(
    ToggleCommentLikeEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    final currentState = state as FeedLoadedState;
    final originalPosts = currentState.posts;
    final originalComment = _findCommentInPosts(
      originalPosts,
      event.postId,
      event.commentId,
    );
    if (originalComment == null) return;
    if (_pendingCommentLikeIds.contains(event.commentId)) return;
    _pendingCommentLikeIds.add(event.commentId);

    final optimisticComment = originalComment.copyWith(
      isLiked: !originalComment.isLiked,
      likeCount:
          (!originalComment.isLiked
                  ? originalComment.likeCount + 1
                  : originalComment.likeCount - 1)
              .clamp(0, 999999),
    );
    emit(
      currentState.copyWith(
        posts: _replaceCommentInPosts(
          originalPosts,
          event.postId,
          optimisticComment,
        ),
      ),
    );

    try {
      final result = await feedRepository.toggleCommentLike(
        postId: event.postId,
        commentId: event.commentId,
      );
      if (result.commentId != event.commentId) {
        throw const FormatException(
          'Comment-like response did not match the requested comment.',
        );
      }

      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final latestComment =
            _findCommentInPosts(
              latestState.posts,
              event.postId,
              event.commentId,
            ) ??
            originalComment;
        emit(
          latestState.copyWith(
            posts: _replaceCommentInPosts(
              latestState.posts,
              event.postId,
              latestComment.copyWith(
                likeCount: result.likeCount,
                isLiked: result.isLikedByCurrentUser,
              ),
            ),
          ),
        );
      }
    } catch (error) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final latestComment =
            _findCommentInPosts(
              latestState.posts,
              event.postId,
              event.commentId,
            ) ??
            originalComment;
        emit(
          latestState.copyWith(
            posts: _replaceCommentInPosts(
              latestState.posts,
              event.postId,
              latestComment.copyWith(
                likeCount: originalComment.likeCount,
                isLiked: originalComment.isLiked,
              ),
            ),
            actionFeedbackMessage:
                'Failed to update comment like: ${error.toString()}',
          ),
        );
      }
    } finally {
      _pendingCommentLikeIds.remove(event.commentId);
    }
  }

  Comment? _findCommentInPosts(List<Post> posts, int postId, int commentId) {
    final matches = posts.where((post) => post.id == postId);
    if (matches.isEmpty) return null;
    return _findComment(matches.first.comments, commentId);
  }

  Comment? _findComment(List<Comment> comments, int commentId) {
    for (final comment in comments) {
      if (comment.id == commentId) return comment;
      final reply = _findComment(comment.replies, commentId);
      if (reply != null) return reply;
    }
    return null;
  }

  List<Post> _replaceCommentInPosts(
    List<Post> posts,
    int postId,
    Comment updatedComment,
  ) {
    return posts.map((post) {
      if (post.id != postId) return post;
      return post.copyWith(
        comments: replaceCommentInTree(
          post.comments,
          updatedComment.id,
          updatedComment,
        ),
      );
    }).toList();
  }

  Future<void> _onAddStory(AddStoryEvent event, Emitter<FeedState> emit) async {
    if (state is! FeedLoadedState && state is! FeedEmptyState) return;

    if (state is FeedLoadedState) {
      final loadedState = state as FeedLoadedState;
      if (loadedState.isPublishingStory) return;
      emit(
        loadedState.copyWith(
          isPublishingStory: true,
          actionFeedbackMessage: null,
        ),
      );
    }

    final currentStories = state is FeedLoadedState
        ? (state as FeedLoadedState).stories
        : (state as FeedEmptyState).stories;

    try {
      final updatedStory = await feedRepository.addStory(
        caption: event.caption,
        imageUrl: event.imageUrl,
        imageBytes: event.imageBytes,
        fileName: event.fileName,
        startupId: event.startupId,
      );

      final newStories = List<Story>.from(currentStories);
      final existingIdx = newStories.indexWhere(
        (s) => s.isUserStory || s.name == 'Your Story',
      );

      if (existingIdx != -1) {
        final existing = newStories[existingIdx];
        final mergedSlides = List<String>.from(existing.slides);
        final mergedSlideIds = List<int>.from(existing.slideIds);
        final mergedSlideSeen = List<bool>.from(existing.slideSeen);
        final mergedCaptions = List<String>.from(existing.slideCaptions);
        final mergedStoryIds = List<int>.from(existing.slideStoryIds);
        final mergedCreatedAts = List<DateTime>.from(existing.slideCreatedAts);

        // Safeguard: populate from top-level fields if lists were empty
        if (mergedSlides.isEmpty && existing.storyImageUrl.isNotEmpty) {
          mergedSlides.add(existing.storyImageUrl);
          mergedSlideIds.add(0);
          mergedSlideSeen.add(false);
          mergedCaptions.add(existing.caption);
          mergedStoryIds.add(existing.id);
          mergedCreatedAts.add(existing.createdAt);
        }

        // Align existing parallel lists
        while (mergedCaptions.length < mergedSlides.length) {
          mergedCaptions.add(existing.caption);
        }
        while (mergedSlideIds.length < mergedSlides.length) {
          mergedSlideIds.add(0);
        }
        while (mergedSlideSeen.length < mergedSlides.length) {
          mergedSlideSeen.add(false);
        }
        while (mergedStoryIds.length < mergedSlides.length) {
          mergedStoryIds.add(existing.id);
        }
        while (mergedCreatedAts.length < mergedSlides.length) {
          mergedCreatedAts.add(existing.createdAt);
        }

        // Prepare incoming slides from API response
        final incomingSlides = updatedStory.slides.isNotEmpty
            ? updatedStory.slides
            : (updatedStory.storyImageUrl.isNotEmpty
                  ? [updatedStory.storyImageUrl]
                  : <String>[]);
        final incomingCaptions = updatedStory.slideCaptions.isNotEmpty
            ? updatedStory.slideCaptions
            : List.filled(incomingSlides.length, updatedStory.caption);
        final incomingStoryIds = updatedStory.slideStoryIds.isNotEmpty
            ? updatedStory.slideStoryIds
            : List.filled(incomingSlides.length, updatedStory.id);
        final incomingSlideIds = updatedStory.slideIds.isNotEmpty
            ? updatedStory.slideIds
            : List.filled(incomingSlides.length, 0);
        final incomingSlideSeen = updatedStory.slideSeen.isNotEmpty
            ? updatedStory.slideSeen
            : List.filled(incomingSlides.length, false);
        final incomingCreatedAts = updatedStory.slideCreatedAts.isNotEmpty
            ? updatedStory.slideCreatedAts
            : List.filled(incomingSlides.length, updatedStory.createdAt);

        // Append new slides while preventing duplicate insertion
        for (int i = 0; i < incomingSlides.length; i++) {
          final slideUrl = incomingSlides[i];
          final slideId = i < incomingStoryIds.length
              ? incomingStoryIds[i]
              : updatedStory.id;
          final persistedSlideId = i < incomingSlideIds.length
              ? incomingSlideIds[i]
              : 0;
          final slideCaption = i < incomingCaptions.length
              ? incomingCaptions[i]
              : updatedStory.caption;
          final slideCreatedAt = i < incomingCreatedAts.length
              ? incomingCreatedAts[i]
              : updatedStory.createdAt;
          final slideSeen =
              i < incomingSlideSeen.length && incomingSlideSeen[i];

          final isDuplicate = persistedSlideId > 0
              ? mergedSlideIds.contains(persistedSlideId)
              : mergedSlides.asMap().entries.any(
                  (entry) =>
                      entry.value == slideUrl &&
                      entry.key < mergedStoryIds.length &&
                      mergedStoryIds[entry.key] == slideId,
                );

          if (!isDuplicate) {
            mergedSlides.add(slideUrl);
            mergedSlideIds.add(persistedSlideId);
            mergedSlideSeen.add(slideSeen);
            mergedCaptions.add(slideCaption);
            mergedStoryIds.add(slideId);
            mergedCreatedAts.add(slideCreatedAt);
          }
        }

        newStories[existingIdx] = existing.copyWith(
          slides: mergedSlides,
          slideIds: mergedSlideIds,
          slideSeen: mergedSlideSeen,
          slideCaptions: mergedCaptions,
          slideStoryIds: mergedStoryIds,
          slideCreatedAts: mergedCreatedAts,
          storyImageUrl: mergedSlides.isNotEmpty
              ? mergedSlides.last
              : updatedStory.storyImageUrl,
          createdAt: updatedStory.createdAt,
          hasUnviewed: mergedSlideSeen.any((seen) => !seen),
          viewsCount: existing.viewsCount + updatedStory.viewsCount,
          caption: mergedCaptions.isNotEmpty
              ? mergedCaptions.last
              : updatedStory.caption,
        );
      } else {
        newStories.insert(
          0,
          updatedStory.copyWith(
            hasUnviewed: updatedStory.slideSeen.isNotEmpty
                ? updatedStory.slideSeen.any((seen) => !seen)
                : updatedStory.hasUnviewed,
            isUserStory: true,
          ),
        );
      }

      if (state is FeedLoadedState) {
        emit(
          (state as FeedLoadedState).copyWith(
            stories: newStories,
            isPublishingStory: false,
            actionFeedbackMessage: 'Story added successfully! 🚀',
          ),
        );
      } else if (state is FeedEmptyState) {
        emit(
          FeedEmptyState(
            message: (state as FeedEmptyState).message,
            stories: newStories,
            currentMode: (state as FeedEmptyState).currentMode,
          ),
        );
      }

      event.completer?.complete(updatedStory);
    } catch (e) {
      if (state is FeedLoadedState) {
        emit(
          (state as FeedLoadedState).copyWith(
            isPublishingStory: false,
            actionFeedbackMessage: 'Failed to add story: ${e.toString()}',
          ),
        );
      }
      event.completer?.completeError(e);
    }
  }

  Future<void> _onMarkStoryAsViewed(
    MarkStoryAsViewedEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    final currentState = state as FeedLoadedState;

    Story? targetStory;
    for (final story in currentState.stories) {
      if (story.id == event.storyId ||
          story.slideStoryIds.contains(event.storyId)) {
        targetStory = story;
        break;
      }
    }
    if (targetStory == null ||
        targetStory.isUserStory ||
        targetStory.name == 'Your Story') {
      return;
    }

    try {
      final newViewsCount = await feedRepository.recordStoryView(event.storyId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final confirmedStories = latestState.stories.map((s) {
          final matchingSlideIndexes = <int>[
            for (var index = 0; index < s.slideStoryIds.length; index++)
              if (s.slideStoryIds[index] == event.storyId) index,
          ];
          if (matchingSlideIndexes.isEmpty && s.id == event.storyId) {
            return s.copyWith(viewsCount: newViewsCount);
          }

          if (matchingSlideIndexes.isEmpty) return s;

          final firstMatchingIndex = matchingSlideIndexes.first;
          final previousViewsCount =
              firstMatchingIndex < s.slideViewsCounts.length
              ? s.slideViewsCounts[firstMatchingIndex]
              : 0;
          final slideViewsCounts = List<int>.generate(
            s.slideStoryIds.length,
            (index) => s.slideStoryIds[index] == event.storyId
                ? newViewsCount
                : (index < s.slideViewsCounts.length
                      ? s.slideViewsCounts[index]
                      : 0),
          );
          final totalViewsCount =
              s.viewsCount + newViewsCount - previousViewsCount;
          return s.copyWith(
            viewsCount: totalViewsCount < 0 ? 0 : totalViewsCount,
            slideViewsCounts: slideViewsCounts,
          );
        }).toList();
        emit(latestState.copyWith(stories: confirmedStories));
      }
    } catch (_) {}
  }

  Future<void> _onMarkStorySlideSeen(
    MarkStorySlideSeenEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (event.slideId <= 0 ||
        state is! FeedLoadedState ||
        _pendingSeenSlideIds.contains(event.slideId)) {
      return;
    }

    final currentState = state as FeedLoadedState;
    Story? currentStory;
    for (final story in currentState.stories) {
      if (story.slideIds.contains(event.slideId)) {
        currentStory = story;
        break;
      }
    }
    if (currentStory == null) return;

    final slideIndex = currentStory.slideIds.indexOf(event.slideId);
    if (slideIndex < currentStory.slideSeen.length &&
        currentStory.slideSeen[slideIndex]) {
      return;
    }

    final requestEpoch = _accountEpoch;
    _pendingSeenSlideIds.add(event.slideId);
    try {
      final result = await feedRepository.markStorySlideSeen(event.slideId);
      if (result.slideId != event.slideId || !result.isViewed) {
        throw FormatException(
          'Server did not confirm story slide ${event.slideId} as viewed.',
        );
      }
      if (requestEpoch != _accountEpoch || state is! FeedLoadedState) return;

      final latestState = state as FeedLoadedState;
      final updatedStories = latestState.stories.map((story) {
        final currentSlideIndex = story.slideIds.indexOf(event.slideId);
        if (currentSlideIndex == -1) return story;

        final slideSeen = List<bool>.generate(
          story.slideIds.length,
          (index) =>
              index < story.slideSeen.length ? story.slideSeen[index] : false,
        );
        slideSeen[currentSlideIndex] = true;
        return story.copyWith(
          slideSeen: slideSeen,
          hasUnviewed:
              !result.isStoryFullyViewed || slideSeen.any((seen) => !seen),
        );
      }).toList();
      emit(latestState.copyWith(stories: updatedStories));
    } catch (error) {
      if (requestEpoch == _accountEpoch && state is FeedLoadedState) {
        emit(
          (state as FeedLoadedState).copyWith(
            actionFeedbackMessage:
                'Failed to save story seen state: ${error.toString()}',
          ),
        );
      }
    } finally {
      if (requestEpoch == _accountEpoch) {
        _pendingSeenSlideIds.remove(event.slideId);
      }
    }
  }

  Future<void> _onToggleStoryLike(
    ToggleStoryLikeEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    final currentState = state as FeedLoadedState;

    final storyIndex = currentState.stories.indexWhere(
      (s) => s.id == event.storyId,
    );
    if (storyIndex == -1) return;

    final originalStory = currentState.stories[storyIndex];
    if (originalStory.isUserStory || originalStory.name == 'Your Story') return;

    final optimisticIsLiked = !originalStory.isLiked;
    final optimisticStories = List<Story>.from(currentState.stories);
    optimisticStories[storyIndex] = originalStory.copyWith(
      isLiked: optimisticIsLiked,
    );
    emit(currentState.copyWith(stories: optimisticStories));

    try {
      final result = await feedRepository.toggleStoryLike(event.storyId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.stories.indexWhere(
          (s) => s.id == event.storyId,
        );
        if (currentIdx != -1) {
          final confirmedStories = List<Story>.from(latestState.stories);
          confirmedStories[currentIdx] = latestState.stories[currentIdx]
              .copyWith(isLiked: result.isLiked);
          emit(latestState.copyWith(stories: confirmedStories));
        }
      }
    } catch (_) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final currentIdx = latestState.stories.indexWhere(
          (s) => s.id == event.storyId,
        );
        if (currentIdx != -1) {
          final revertedStories = List<Story>.from(latestState.stories);
          revertedStories[currentIdx] = originalStory;
          emit(latestState.copyWith(stories: revertedStories));
        }
      }
    }
  }

  Future<void> _onDeleteStory(
    DeleteStoryEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState && state is! FeedEmptyState) return;

    try {
      // 1. Send delete request and wait for backend confirmation
      await feedRepository.deleteStory(event.storyId);

      // Verify state still active after asynchronous call
      if (state is! FeedLoadedState && state is! FeedEmptyState) return;

      final currentStories = state is FeedLoadedState
          ? (state as FeedLoadedState).stories
          : (state as FeedEmptyState).stories;

      // 2. Perform slide-level deletion locally
      final remainingStories = currentStories
          .map<Story?>((s) {
            final hasSlideIdMatch = s.slideStoryIds.contains(event.storyId);
            final hasRootIdMatch = s.id == event.storyId;

            if (!hasSlideIdMatch && !hasRootIdMatch) {
              return s; // Unrelated story: preserve unchanged
            }

            final newSlides = List<String>.from(s.slides);
            final newCaptions = List<String>.from(s.slideCaptions);
            final newStoryIds = List<int>.from(s.slideStoryIds);
            final newCreatedAts = List<DateTime>.from(s.slideCreatedAts);
            final newSlideIds = List<int>.from(s.slideIds);
            final newSlideSeen = List<bool>.from(s.slideSeen);
            while (newSlideIds.length < newSlides.length) {
              newSlideIds.add(0);
            }
            while (newSlideSeen.length < newSlides.length) {
              newSlideSeen.add(false);
            }

            final removeIndices = <int>[];

            if (hasSlideIdMatch) {
              for (var index = 0; index < s.slideStoryIds.length; index++) {
                if (s.slideStoryIds[index] == event.storyId) {
                  removeIndices.add(index);
                }
              }
            } else if (hasRootIdMatch) {
              // Root ID matched, but slideStoryIds did not contain event.storyId
              if (s.slides.length <= 1) {
                // Single slide or empty: root ID represents the only slide
                if (s.slides.isNotEmpty) removeIndices.add(0);
              } else {
                // Multi-slide story without matching slideStoryId:
                // Conservative legacy handling per spec: do not silently delete entire multi-slide story
                // and do not fabricate an arbitrary removal index.
                return s;
              }
            }

            for (final removeIdx in removeIndices.reversed) {
              if (removeIdx < newSlides.length) newSlides.removeAt(removeIdx);
              if (removeIdx < newCaptions.length)
                newCaptions.removeAt(removeIdx);
              if (removeIdx < newStoryIds.length)
                newStoryIds.removeAt(removeIdx);
              if (removeIdx < newCreatedAts.length)
                newCreatedAts.removeAt(removeIdx);
              if (removeIdx < newSlideIds.length)
                newSlideIds.removeAt(removeIdx);
              if (removeIdx < newSlideSeen.length)
                newSlideSeen.removeAt(removeIdx);
            }
            if (s.slides.isEmpty && hasRootIdMatch) {
              newSlides.clear();
            }

            if (newSlides.isEmpty) {
              if (s.isUserStory || s.name == 'Your Story') {
                return s.copyWith(
                  id: 0,
                  slides: const [],
                  slideIds: const [],
                  slideSeen: const [],
                  slideCaptions: const [],
                  slideStoryIds: const [],
                  slideCreatedAts: const [],
                  storyImageUrl: '',
                  caption: '',
                  hasUnviewed: false,
                  viewsCount: 0,
                );
              } else {
                return null; // Omit other authors when no slides remain
              }
            }

            return s.copyWith(
              id: newStoryIds.isNotEmpty ? newStoryIds.first : s.id,
              slides: newSlides,
              slideIds: newSlideIds,
              slideSeen: newSlideSeen,
              hasUnviewed: newSlideSeen.any((seen) => !seen),
              slideCaptions: newCaptions,
              slideStoryIds: newStoryIds,
              slideCreatedAts: newCreatedAts,
              storyImageUrl: newSlides.isNotEmpty
                  ? newSlides.last
                  : s.storyImageUrl,
              createdAt: newCreatedAts.isNotEmpty
                  ? newCreatedAts.last
                  : s.createdAt,
              caption: newCaptions.isNotEmpty ? newCaptions.last : s.caption,
            );
          })
          .whereType<Story>()
          .toList();

      // 3. Emit updated state with confirmation message
      if (state is FeedLoadedState) {
        emit(
          (state as FeedLoadedState).copyWith(
            stories: remainingStories,
            actionFeedbackMessage: 'Story deleted successfully.',
          ),
        );
      } else if (state is FeedEmptyState) {
        emit(
          FeedEmptyState(
            message: (state as FeedEmptyState).message,
            stories: remainingStories,
            currentMode: (state as FeedEmptyState).currentMode,
          ),
        );
      }
    } catch (e) {
      if (state is FeedLoadedState) {
        emit(
          (state as FeedLoadedState).copyWith(
            actionFeedbackMessage: 'Failed to delete story: ${e.toString()}',
          ),
        );
      }
    }
  }

  Future<void> _onLoadStoryViewers(
    LoadStoryViewersEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    final currentState = state as FeedLoadedState;
    if (currentState.loadingStoryViewers[event.storyId] == true) return;

    final loadingMap = Map<int, bool>.from(currentState.loadingStoryViewers);
    loadingMap[event.storyId] = true;
    emit(currentState.copyWith(loadingStoryViewers: loadingMap));

    try {
      final viewers = await feedRepository.getStoryViewers(event.storyId);
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final viewersMap = Map<int, List<StoryViewerModel>>.from(
          latestState.storyViewers,
        );
        final doneLoadingMap = Map<int, bool>.from(
          latestState.loadingStoryViewers,
        );
        viewersMap[event.storyId] = viewers;
        doneLoadingMap[event.storyId] = false;
        emit(
          latestState.copyWith(
            storyViewers: viewersMap,
            loadingStoryViewers: doneLoadingMap,
          ),
        );
      }
    } catch (_) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final doneLoadingMap = Map<int, bool>.from(
          latestState.loadingStoryViewers,
        );
        doneLoadingMap[event.storyId] = false;
        emit(latestState.copyWith(loadingStoryViewers: doneLoadingMap));
      }
    }
  }

  Future<void> _onUpdateComment(
    UpdateCommentEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingUpdateCommentIds.contains(event.commentId)) return;
    _pendingUpdateCommentIds.add(event.commentId);

    try {
      final updatedComment = await feedRepository.updateComment(
        postId: event.postId,
        commentId: event.commentId,
        content: event.content,
      );

      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final updatedPosts = latestState.posts.map((p) {
          if (p.id != event.postId) return p;
          final updatedComments = _replaceCommentInList(
            p.comments,
            updatedComment,
          );
          return p.copyWith(comments: updatedComments);
        }).toList();

        emit(
          latestState.copyWith(
            posts: updatedPosts,
            actionFeedbackMessage: 'Comment updated',
          ),
        );
      }
      event.completer?.complete();
    } catch (error) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        emit(
          latestState.copyWith(
            actionFeedbackMessage:
                'Failed to update comment: ${error.toString()}',
          ),
        );
      }
      event.completer?.completeError(error);
    } finally {
      _pendingUpdateCommentIds.remove(event.commentId);
    }
  }

  Future<void> _onDeleteComment(
    DeleteCommentEvent event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoadedState) return;
    if (_pendingDeleteCommentIds.contains(event.commentId)) return;
    _pendingDeleteCommentIds.add(event.commentId);

    try {
      final commentCount = await feedRepository.deleteComment(
        postId: event.postId,
        commentId: event.commentId,
      );

      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        final updatedPosts = latestState.posts.map((p) {
          if (p.id != event.postId) return p;
          final updatedComments = _removeCommentFromList(
            p.comments,
            event.commentId,
          );
          return p.copyWith(
            comments: updatedComments,
            commentCount: commentCount,
          );
        }).toList();

        emit(
          latestState.copyWith(
            posts: updatedPosts,
            actionFeedbackMessage: 'Comment deleted',
          ),
        );
      }
      event.completer?.complete();
    } catch (error) {
      if (state is FeedLoadedState) {
        final latestState = state as FeedLoadedState;
        emit(
          latestState.copyWith(
            actionFeedbackMessage:
                'Failed to delete comment: ${error.toString()}',
          ),
        );
      }
      event.completer?.completeError(error);
    } finally {
      _pendingDeleteCommentIds.remove(event.commentId);
    }
  }

  /// Recursively replaces the comment/reply with matching ID in the tree.
  List<Comment> _replaceCommentInList(List<Comment> comments, Comment updated) {
    return comments.map((c) {
      if (c.id == updated.id) return updated;
      if (c.replies.isNotEmpty) {
        return c.copyWith(replies: _replaceCommentInList(c.replies, updated));
      }
      return c;
    }).toList();
  }

  /// Recursively removes the comment/reply with matching ID from the tree.
  List<Comment> _removeCommentFromList(List<Comment> comments, int commentId) {
    final result = <Comment>[];
    for (final c in comments) {
      if (c.id == commentId) continue;
      if (c.replies.isNotEmpty) {
        result.add(
          c.copyWith(replies: _removeCommentFromList(c.replies, commentId)),
        );
      } else {
        result.add(c);
      }
    }
    return result;
  }
}

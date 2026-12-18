import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/post.dart';
import '../bloc/feed_bloc.dart';
import '../pages/create_story_page.dart';
import '../pages/story_viewer_page.dart';

class StoriesTray extends StatelessWidget {
  final List<Story> stories;

  const StoriesTray({super.key, required this.stories});

  List<Story> _getGroupedStories() {
    // 1. Combine all user stories into a single 'Your Story' entry with multiple slides!
    final userStories = stories
        .where((s) => s.isUserStory || s.name == 'Your Story')
        .toList();

    final List<String> combinedSlides = [];
    final List<int> combinedSlideIds = [];
    final List<bool> combinedSlideSeen = [];
    final List<String> combinedCaptions = [];
    final List<int> combinedStoryIds = [];
    final List<DateTime> combinedCreatedAts = [];
    final List<int> combinedViewsCounts = [];
    String latestImageUrl = '';
    String latestCaption = '';
    bool anyUnviewed = false;
    int totalViews = 0;
    int userStoryId = 0;
    DateTime? latestStoryCreatedAt;
    String userAvatar = '';

    for (final s in userStories) {
      if (s.avatarUrl.isNotEmpty && userAvatar.isEmpty) {
        userAvatar = s.avatarUrl;
      }
      if (s.slides.isNotEmpty) {
        combinedSlides.addAll(s.slides);
        combinedSlideIds.addAll(
          s.slideIds.isNotEmpty ? s.slideIds : List.filled(s.slides.length, 0),
        );
        combinedSlideSeen.addAll(
          s.slideSeen.isNotEmpty
              ? s.slideSeen
              : List.filled(s.slides.length, false),
        );
        if (s.slideCaptions.isNotEmpty) {
          combinedCaptions.addAll(s.slideCaptions);
        } else {
          combinedCaptions.addAll(List.filled(s.slides.length, s.caption));
        }
        if (s.slideStoryIds.isNotEmpty) {
          combinedStoryIds.addAll(s.slideStoryIds);
        } else {
          combinedStoryIds.addAll(List.filled(s.slides.length, s.id));
        }
        if (s.slideCreatedAts.isNotEmpty) {
          combinedCreatedAts.addAll(s.slideCreatedAts);
        } else {
          combinedCreatedAts.addAll(List.filled(s.slides.length, s.createdAt));
        }
        combinedViewsCounts.addAll(
          s.slideViewsCounts.isNotEmpty
              ? s.slideViewsCounts
              : List.filled(s.slides.length, s.viewsCount),
        );
        latestImageUrl = s.slides.last;
      } else if (s.id != 0 && s.storyImageUrl.isNotEmpty) {
        combinedSlides.add(s.storyImageUrl);
        combinedSlideIds.add(0);
        combinedSlideSeen.add(false);
        combinedCaptions.add(s.caption);
        combinedStoryIds.add(s.id);
        combinedCreatedAts.add(s.createdAt);
        combinedViewsCounts.add(s.viewsCount);
        latestImageUrl = s.storyImageUrl;
      }
      if (s.caption.isNotEmpty) latestCaption = s.caption;
      if (s.hasUnviewed) anyUnviewed = true;
      totalViews += s.viewsCount;
      if (s.id != 0 && userStoryId == 0) userStoryId = s.id;
      if (latestStoryCreatedAt == null ||
          s.createdAt.isAfter(latestStoryCreatedAt)) {
        latestStoryCreatedAt = s.createdAt;
      }
    }

    while (combinedCaptions.length < combinedSlides.length) {
      combinedCaptions.add(latestCaption);
    }
    while (combinedSlideIds.length < combinedSlides.length) {
      combinedSlideIds.add(0);
    }
    while (combinedSlideSeen.length < combinedSlides.length) {
      combinedSlideSeen.add(false);
    }
    while (combinedStoryIds.length < combinedSlides.length) {
      combinedStoryIds.add(userStoryId);
    }
    while (combinedCreatedAts.length < combinedSlides.length) {
      combinedCreatedAts.add(latestStoryCreatedAt ?? DateTime.now());
    }
    while (combinedViewsCounts.length < combinedSlides.length) {
      combinedViewsCounts.add(0);
    }

    final userStory = Story(
      id: userStoryId,
      authorUserId: userStories.isNotEmpty ? userStories.first.authorUserId : 0,
      name: 'Your Story',
      avatarUrl: userAvatar.isNotEmpty ? userAvatar : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
      storyImageUrl: latestImageUrl.isNotEmpty ? latestImageUrl : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=800',
      caption: latestCaption,
      createdAt: latestStoryCreatedAt ?? DateTime.now(),
      isUserStory: true,
      hasUnviewed: anyUnviewed,
      viewsCount: totalViews,
      slides: combinedSlides,
      slideIds: combinedSlideIds,
      slideSeen: combinedSlideSeen,
      slideCaptions: combinedCaptions,
      slideStoryIds: combinedStoryIds,
      slideCreatedAts: combinedCreatedAts,
      slideViewsCounts: combinedViewsCounts,
    );

    // 2. Keep unique entries for all other users
    final Map<String, Story> otherUsersMap = {};
    for (final s in stories) {
      if (!s.isUserStory && s.name != 'Your Story') {
        if (!otherUsersMap.containsKey(s.name)) {
          final sCaptions = s.slideCaptions.isNotEmpty
              ? List<String>.from(s.slideCaptions)
              : (s.slides.isNotEmpty
                    ? List.filled(s.slides.length, s.caption)
                    : [s.caption]);
          final sStoryIds = s.slideStoryIds.isNotEmpty
              ? List<int>.from(s.slideStoryIds)
              : (s.slides.isNotEmpty
                    ? List.filled(s.slides.length, s.id)
                    : [s.id]);
          final sCreatedAts = s.slideCreatedAts.isNotEmpty
              ? List<DateTime>.from(s.slideCreatedAts)
              : (s.slides.isNotEmpty
                    ? List.filled(s.slides.length, s.createdAt)
                    : [s.createdAt]);
          final sSlideIds = s.slideIds.isNotEmpty
              ? List<int>.from(s.slideIds)
              : List.filled(sStoryIds.length, 0);
          final sSlideSeen = s.slideSeen.isNotEmpty
              ? List<bool>.from(s.slideSeen)
              : List.filled(sStoryIds.length, false);
          final sViewsCounts = s.slideViewsCounts.isNotEmpty
              ? List<int>.from(s.slideViewsCounts)
              : List.filled(sStoryIds.length, s.viewsCount);
          otherUsersMap[s.name] = s.copyWith(
            slideIds: sSlideIds,
            slideSeen: sSlideSeen,
            slideCaptions: sCaptions,
            slideStoryIds: sStoryIds,
            slideCreatedAts: sCreatedAts,
            slideViewsCounts: sViewsCounts,
          );
        } else {
          final existing = otherUsersMap[s.name]!;
          final mergedSlides = List<String>.from(existing.slides);
          final mergedSlideIds = List<int>.from(existing.slideIds);
          final mergedSlideSeen = List<bool>.from(existing.slideSeen);
          final mergedCaptions = List<String>.from(existing.slideCaptions);
          final mergedStoryIds = List<int>.from(existing.slideStoryIds);
          final mergedCreatedAts = List<DateTime>.from(
            existing.slideCreatedAts,
          );
          final mergedViewsCounts = List<int>.from(existing.slideViewsCounts);
          if (s.slides.isNotEmpty) {
            mergedSlides.addAll(s.slides);
            mergedSlideIds.addAll(
              s.slideIds.isNotEmpty
                  ? s.slideIds
                  : List.filled(s.slides.length, 0),
            );
            mergedSlideSeen.addAll(
              s.slideSeen.isNotEmpty
                  ? s.slideSeen
                  : List.filled(s.slides.length, false),
            );
            if (s.slideCaptions.isNotEmpty) {
              mergedCaptions.addAll(s.slideCaptions);
            } else {
              mergedCaptions.addAll(List.filled(s.slides.length, s.caption));
            }
            if (s.slideStoryIds.isNotEmpty) {
              mergedStoryIds.addAll(s.slideStoryIds);
            } else {
              mergedStoryIds.addAll(List.filled(s.slides.length, s.id));
            }
            if (s.slideCreatedAts.isNotEmpty) {
              mergedCreatedAts.addAll(s.slideCreatedAts);
            } else {
              mergedCreatedAts.addAll(
                List.filled(s.slides.length, s.createdAt),
              );
            }
            mergedViewsCounts.addAll(
              s.slideViewsCounts.isNotEmpty
                  ? s.slideViewsCounts
                  : List.filled(s.slides.length, s.viewsCount),
            );
          } else {
            mergedSlides.add(s.storyImageUrl);
            mergedSlideIds.add(0);
            mergedSlideSeen.add(false);
            mergedCaptions.add(s.caption);
            mergedStoryIds.add(s.id);
            mergedCreatedAts.add(s.createdAt);
            mergedViewsCounts.add(s.viewsCount);
          }
          otherUsersMap[s.name] = existing.copyWith(
            slides: mergedSlides,
            slideIds: mergedSlideIds,
            slideSeen: mergedSlideSeen,
            slideCaptions: mergedCaptions,
            slideStoryIds: mergedStoryIds,
            slideCreatedAts: mergedCreatedAts,
            slideViewsCounts: mergedViewsCounts,
            hasUnviewed: existing.hasUnviewed || s.hasUnviewed,
          );
        }
      }
    }

    return [userStory, ...otherUsersMap.values];
  }

  void _openCreateStory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<FeedBloc>(),
          child: const CreateStoryPage(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupedStories = _getGroupedStories();
    final userStory = groupedStories.first;

    // Viewable stories for the viewer
    final viewableStories = groupedStories
        .where((s) => s.slides.isNotEmpty || s.id != 0)
        .toList();

    return Container(
      height: 105,
      color: AppColors.white,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: groupedStories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final story = groupedStories[index];
          if (index == 0) {
            return _buildYourStoryItem(context, userStory, viewableStories);
          }
          return _buildStoryItem(context, story, viewableStories);
        },
      ),
    );
  }

  Widget _buildYourStoryItem(
    BuildContext context,
    Story userStory,
    List<Story> allViewableStories,
  ) {
    final hasSlides = userStory.slides.isNotEmpty;

    return GestureDetector(
      onTap: () {
        if (hasSlides) {
          // View your stories
          final initialIdx = allViewableStories.indexOf(userStory);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: context.read<FeedBloc>(),
                child: StoryViewerPage(
                  stories: allViewableStories,
                  initialIndex: initialIdx >= 0 ? initialIdx : 0,
                ),
              ),
            ),
          );
        } else {
          // No story posted yet -> Open Create Story
          _openCreateStory(context);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 62,
                height: 62,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: hasSlides && userStory.hasUnviewed
                      ? const LinearGradient(
                          colors: [
                            AppColors.cyanPrimary, // Cyan
                            AppColors.purpleGlow, // Indigo
                            AppColors.purpleAccent, // Purple
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  border: hasSlides && !userStory.hasUnviewed
                      ? Border.all(color: AppColors.navInactive, width: 2.2)
                      : (!hasSlides
                            ? Border.all(
                                color: AppColors.purpleGlow.withValues(
                                  alpha: 0.6,
                                ),
                                width: 2,
                              )
                            : null),
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.white,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: ClipOval(
                    child: Image.network(
                      userStory.avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.purpleLight,
                        child: const Icon(
                          Icons.person,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Plus icon badge (always accessible to add more stories!)
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: () => _openCreateStory(context),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPurple,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Center(
                      child: Icon(Icons.add, color: Colors.white, size: 13),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Your Story',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryItem(
    BuildContext context,
    Story story,
    List<Story> viewableStories,
  ) {
    return GestureDetector(
      onTap: () {
        final initialIdx = viewableStories.indexOf(story);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<FeedBloc>(),
              child: StoryViewerPage(
                stories: viewableStories,
                initialIndex: initialIdx >= 0 ? initialIdx : 0,
              ),
            ),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: story.hasUnviewed
                  ? const LinearGradient(
                      colors: [
                        AppColors.cyanPrimary, // Cyan
                        AppColors.purpleGlow, // Indigo
                        AppColors.purpleAccent, // Purple
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: story.hasUnviewed ? null : AppColors.borderLight,
              border: story.hasUnviewed
                  ? null
                  : Border.all(color: AppColors.navInactive, width: 2.2),
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white,
              ),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: Image.network(
                  story.avatarUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.purpleLight,
                    child: const Icon(
                      Icons.person,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 68,
            child: Text(
              story.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

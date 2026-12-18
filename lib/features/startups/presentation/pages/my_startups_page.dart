import 'dart:io';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../home/domain/entities/post.dart';
import '../../../home/presentation/bloc/feed_bloc.dart';
import '../../../home/presentation/bloc/feed_event.dart';
import '../../../home/presentation/bloc/feed_state.dart';
import '../../../home/presentation/pages/post_detail_page.dart';
import '../../../home/presentation/widgets/post_card.dart';
import '../../../home/presentation/widgets/quick_create_box.dart';
import '../widgets/share_startup_modal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/file_download_helper.dart';
import '../../../startups/presentation/pages/submit_verification_page.dart';
import '../../domain/entities/startups.dart';
import '../../domain/repositories/startups_repository.dart';
import '../bloc/startups_bloc.dart';
import '../bloc/startups_event.dart';
import '../bloc/startups_state.dart';
import '../../../../core/services/dependency_injection.dart';
import '../widgets/dashed_create_card.dart';
import '../widgets/startup_header_card.dart';
import '../widgets/startup_member_tile.dart';
import 'startup_wizard_page.dart';

class MyStartupsPage extends StatelessWidget {
  const MyStartupsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<StartupsBloc>()..add(const LoadMyStartupEvent()),
      child: const _MyStartupsView(),
    );
  }
}

class _MyStartupsView extends StatelessWidget {
  const _MyStartupsView();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: 1, // Default to 'Startup' tab
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: _buildProfileHeader(context),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                TabBar(
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                  ),
                  tabs: const [
                    Tab(text: 'Posts'),
                    Tab(text: 'Startup'),
                    Tab(text: 'Analytics'),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _buildPostsTab(context),
              _buildStartupTab(context),
              _buildAnalyticsPlaceholder(),
            ],
          ),
        ),
      ),
    );
  }

  /// Profile Header matching Figma design
  Widget _buildProfileHeader(BuildContext context) {
    return Column(
      children: [
        // Top Purple Banner
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 110,
              width: double.infinity,
              color: AppColors.primary,
              padding: const EdgeInsets.only(top: 36, right: 16, left: 16),
              child: Row(
                children: [
                  if (Navigator.canPop(context))
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: AppColors.white),
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Back',
                    ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: () {
                      final state = context.read<StartupsBloc>().state;
                      final startup = state is StartupsLoadedState ? state.startup : null;
                      ShareStartupModal.show(context, startup);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.white,
                      side: const BorderSide(color: AppColors.white),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: const Text('Share Profile'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      final state = context.read<StartupsBloc>().state;
                      final startup = state is StartupsLoadedState ? state.startup : null;
                      _navigateToWizard(context, startup);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 15),
                    label: const Text(
                      'Edit',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            // Avatar
            Positioned(
              left: 18,
              bottom: -40,
              child: Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'Youssef\nali rafat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 48),

        // Founder Details
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Youssef ali rafat',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkText,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Pending Review',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.badgeReviewText,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 4),
              Text(
                'Founder & Tech Entrepreneur',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  Text(
                    'Qalyubia',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '  •  ',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  Icon(
                    Icons.language_rounded,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  Text(
                    'https://fikraty.app',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Text(
                'Passionate founder building next-gen tech solutions to connect startups with smart capital.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 12),

              // Badges
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildTagChip('Top Pitcher', AppColors.badgePitcherBg,
                      AppColors.badgePitcherText),
                  _buildTagChip('Fast Growing', AppColors.badgeGrowingBg,
                      AppColors.badgeGrowingText),
                ],
              ),

              const SizedBox(height: 16),

              // Stats Row (Responsive wrap preventing overflow on smaller screens)
              Wrap(
                spacing: 14,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildStatItem('1.2K', 'Followers'),
                  _buildStatItem('348', 'Following'),
                  _buildStatItem('49', 'Investors interested'),
                ],
              ),

              const SizedBox(height: 14),

              // Category Chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Product',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTagChip(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildStatItem(String count, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  /// Startup Tab Content (Empty State or Filled Dashboard)
  Widget _buildStartupTab(BuildContext context) {
    return BlocConsumer<StartupsBloc, StartupsState>(
      listener: (context, state) {
        if (state is StartupActionSuccessState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.message,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
        if (state is StartupsErrorState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is StartupsLoadingState) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (state is StartupsLoadedState) {
          final startup = state.startup;
          if (startup == null) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              child: DashedCreateCard(
                onTap: () => _navigateToWizard(context, null),
              ),
            );
          }
          return _buildStartupDashboard(context, startup);
        }

        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      },
    );
  }

  /// Filled Startup Dashboard
  Widget _buildStartupDashboard(BuildContext context, StartupEntity startup) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        context.read<StartupsBloc>().add(const LoadMyStartupEvent());
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Startup Header Card
            StartupHeaderCard(
              startup: startup,
              onEditPressed: () => _navigateToWizard(context, startup),
              onVerifyPressed: () => _navigateToVerification(context, startup),
            ),

            const SizedBox(height: 22),

            // Fundraising & Traction Section
            if (startup.targetRaise.isNotEmpty || startup.activeUsers.isNotEmpty) ...[
              _buildSectionTitle('Fundraising Ask & Growth Traction'),
              const SizedBox(height: 10),
              _buildFundraisingCard(startup),
              const SizedBox(height: 22),
            ],

            // Problem & Solution Section
            _buildSectionTitle('The Pitch & Business Model'),
            const SizedBox(height: 10),
            _buildInfoCard(
              title: 'The Problem',
              content: startup.problem,
              icon: Icons.lightbulb_outline_rounded,
              iconColor: AppColors.warning,
            ),
            const SizedBox(height: 10),
            _buildInfoCard(
              title: 'The Innovative Solution',
              content: startup.solution,
              icon: Icons.check_circle_outline_rounded,
              iconColor: AppColors.secondary,
            ),
            const SizedBox(height: 10),
            _buildInfoCard(
              title: 'Business Model & Target Market',
              content:
                  '${startup.businessModel}\n\nTarget Market: ${startup.targetMarket}',
              icon: Icons.pie_chart_outline_rounded,
              iconColor: AppColors.blue,
            ),

            const SizedBox(height: 22),

            // Team Members Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionTitle(
                    'Co-Founding Team (${startup.members.length})'),
                TextButton.icon(
                  onPressed: () => _showManageTeamSheet(context, startup),
                  icon: const Icon(Icons.people_alt_rounded, size: 18),
                  label: const Text('Manage Team'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (startup.members.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.tint),
                ),
                child: Center(
                  child: Column(
                    children: [
                      const Text(
                        'No team members added yet.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _showManageTeamSheet(context, startup),
                        icon: const Icon(Icons.person_add_rounded, size: 16),
                        label: const Text('Add Team Members Now'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...startup.members.map(
                (m) => StartupMemberTile(
                  member: m,
                  onEditPressed: () =>
                      _editSingleMemberDirectly(context, startup, m),
                  onDeletePressed: () =>
                      _deleteSingleMemberDirectly(context, startup, m),
                ),
              ),

            const SizedBox(height: 22),

            // Startup Milestones Section (Phase 5)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionTitle(
                    'Milestones & Roadmap (${startup.milestones.length})'),
                TextButton.icon(
                  onPressed: () => _showAddMilestoneSheet(context, startup),
                  icon: const Icon(Icons.add_task_rounded, size: 18),
                  label: const Text('Add Milestone'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (startup.milestones.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.tint),
                ),
                child: Center(
                  child: Column(
                    children: [
                      const Text(
                        'No milestones added yet.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _showAddMilestoneSheet(context, startup),
                        icon: const Icon(Icons.flag_rounded, size: 16),
                        label: const Text('Add Your First Milestone'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...startup.milestones.map(
                (m) => _buildMilestoneTile(context, startup, m),
              ),

            const SizedBox(height: 22),

            // Links & Pitch Deck
            _buildSectionTitle('Links & Investor Presentations'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.tint),
              ),
              child: Column(
                children: [
                  _buildLinkRow(
                    icon: Icons.language_rounded,
                    title: 'Official Website',
                    value: startup.websiteUrl ?? 'Not specified',
                    trailing: startup.websiteUrl != null &&
                            startup.websiteUrl!.isNotEmpty
                        ? const Icon(Icons.open_in_new_rounded,
                            size: 16, color: AppColors.blue)
                        : null,
                    onTap: startup.websiteUrl != null &&
                            startup.websiteUrl!.isNotEmpty
                        ? () {
                            Clipboard.setData(
                                ClipboardData(text: startup.websiteUrl!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Website URL copied: ${startup.websiteUrl}'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        : null,
                  ),
                  const Divider(height: 20),
                  _buildLinkRow(
                    icon: Icons.play_circle_outline_rounded,
                    title: 'Interactive Demo',
                    value: startup.demoUrl ?? 'Not specified',
                    trailing: startup.demoUrl != null &&
                            startup.demoUrl!.isNotEmpty
                        ? const Icon(Icons.play_arrow_rounded,
                            size: 18, color: AppColors.blue)
                        : null,
                    onTap: startup.demoUrl != null &&
                            startup.demoUrl!.isNotEmpty
                        ? () {
                            Clipboard.setData(
                                ClipboardData(text: startup.demoUrl!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Demo URL copied: ${startup.demoUrl}'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        : null,
                  ),
                  const Divider(height: 20),
                  _buildLinkRow(
                    icon: Icons.picture_as_pdf_rounded,
                    title: 'Pitch Deck & Data Room',
                    value: startup.pitchDeckUrl != null
                        ? 'Pitch deck attached & investor-ready'
                        : 'No pitch deck uploaded yet',
                    trailing: const Icon(Icons.visibility_outlined,
                        size: 18, color: AppColors.blue),
                    onTap: () => _showPitchDeckModal(context, startup),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildPostsTab(BuildContext context) {
    return BlocBuilder<FeedBloc, FeedState>(
      builder: (context, feedState) {
        final allPosts = feedState is FeedLoadedState ? feedState.posts : <Post>[];

        // Filter: only show posts authored by the current user or their startup
        final authState = context.watch<AuthBloc>().state;
        final startupsState = context.watch<StartupsBloc>().state;
        final currentUserName = authState.user?.profile.fullName.trim().toLowerCase();
        final currentStartupName = (startupsState is StartupsLoadedState ? startupsState.startup?.name : null)?.trim().toLowerCase();

        final posts = allPosts.where((post) {
          final authorLower = post.authorName.trim().toLowerCase();
          // Current user mock author ID
          if (post.authorUserId == 999) return true;
          // Standard placeholder name or role
          if (authorLower.contains('you')) return true;
          if (authorLower.contains('founder') && post.authorRole.toLowerCase().contains('fikraty')) return true;
          // Match logged-in user profile name
          if (currentUserName != null && currentUserName.isNotEmpty && authorLower == currentUserName) {
            return true;
          }
          // Match current startup name
          if (currentStartupName != null && currentStartupName.isNotEmpty && authorLower == currentStartupName) {
            return true;
          }
          return false;
        }).toList();

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            context.read<FeedBloc>().add(const LoadFeedEvent(isRefresh: true));
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Quick create box to post directly from startup profile
              const QuickCreateBox(),
              const SizedBox(height: 12),

              if (posts.isEmpty) ...[
                const SizedBox(height: 48),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.feed_outlined, size: 56, color: AppColors.textMuted),
                        const SizedBox(height: 16),
                        const Text(
                          'No Posts Yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Share startup milestones, launches, and founder stories with the community.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                ...posts.map((post) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BlocProvider.value(
                              value: context.read<FeedBloc>(),
                              child: PostDetailPage(post: post),
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: PostCard(
                        post: post,
                        isVoting: feedState is FeedLoadedState &&
                            feedState.votingPollPostIds.contains(post.id),
                        onLike: () {
                          context.read<FeedBloc>().add(ToggleLikeEvent(post.id));
                        },
                        onBookmark: () {
                          context.read<FeedBloc>().add(ToggleBookmarkEvent(post.id));
                        },
                        onVote: (optionId) {
                          context.read<FeedBloc>().add(
                                VotePollEvent(
                                  postId: post.id,
                                  pollOptionId: optionId,
                                ),
                              );
                        },
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnalyticsPlaceholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights_rounded, size: 56, color: AppColors.textMuted),
            const SizedBox(height: 16),
            const Text(
              'Profile Analytics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.darkText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Track page visits, investor engagement, and deck downloads once your startup is active.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.navy,
      ),
    );
  }

  Widget _buildFundraisingCard(StartupEntity startup) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.monetization_on_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Fundraising Deal Terms',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        startup.fundingRound,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondarySoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.secondary),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.trending_up_rounded,
                        size: 14, color: AppColors.secondary),
                    SizedBox(width: 4),
                    Text(
                      'Actively Raising',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          // Metric Row 1: Target, Valuation Cap, Min Ticket
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target Goal',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      startup.targetRaise,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkText,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Valuation Cap',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      startup.valuationCap,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Min Ticket',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      startup.minTicket,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Metric Row 2: Monthly Rev, Growth Rate, Instrument
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Rev',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      startup.monthlyRevenue,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Growth Rate',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      startup.growthRate,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stage',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      startup.stageName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (startup.activeUsers.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people_alt_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Active Traction: ${startup.activeUsers}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (startup.useOfFunds.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryTint.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.pie_chart_rounded, size: 16, color: AppColors.badgeReviewText),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Use of Funds: ${startup.useOfFunds}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.badgeReviewText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String content,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.tint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content.isNotEmpty ? content : 'No details specified yet.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkRow({
    required IconData icon,
    required String title,
    required String value,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.navy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  void _showManageTeamSheet(BuildContext context, StartupEntity startup) {
    final bloc = context.read<StartupsBloc>();
    List<StartupMemberEntity> currentMembers = List.from(startup.members);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetCtx).size.height * 0.85,
            ),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.people_alt_rounded,
                              color: AppColors.primary, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Manage Startup Team',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                              ),
                            ),
                            Text(
                              '${currentMembers.length} member(s) listed',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(sheetCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Add, edit roles, or update co-founders and team members without re-editing the rest of your startup profile.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Members List
                Expanded(
                  child: currentMembers.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.group_off_rounded,
                                    size: 48, color: AppColors.textMuted),
                                const SizedBox(height: 12),
                                const Text(
                                  'No Team Members Added',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Add your co-founders and key specialists below to build investor credibility.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: currentMembers.length,
                          itemBuilder: (ctx, index) {
                            final member = currentMembers[index];
                            return StartupMemberTile(
                              member: member,
                              onEditPressed: () {
                                _showMemberFormDialog(
                                  context: sheetCtx,
                                  initialMember: member,
                                  title: 'Edit Team Member',
                                  confirmLabel: 'Update Member',
                                  onConfirm: (updated) {
                                    setSheetState(() {
                                      currentMembers[index] = updated;
                                    });
                                  },
                                );
                              },
                              onDeletePressed: () {
                                setSheetState(() {
                                  currentMembers.removeAt(index);
                                });
                              },
                            );
                          },
                        ),
                ),

                const SizedBox(height: 12),
                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _showMemberFormDialog(
                            context: sheetCtx,
                            title: 'Add New Member',
                            confirmLabel: 'Add to Team',
                            onConfirm: (newMember) {
                              setSheetState(() {
                                currentMembers.add(newMember);
                              });
                            },
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.person_add_rounded, size: 18),
                        label: const Text(
                          'Add Member',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final updatedStartup =
                              startup.copyWith(members: currentMembers);
                          bloc.add(
                              SaveStartupEvent(updatedStartup, isEditing: true));
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Row(
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      color: AppColors.white, size: 20),
                                  SizedBox(width: 10),
                                  Text(
                                    'Team updated successfully!',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text(
                          'Save Changes',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _editSingleMemberDirectly(
    BuildContext context,
    StartupEntity startup,
    StartupMemberEntity member,
  ) {
    final bloc = context.read<StartupsBloc>();
    _showMemberFormDialog(
      context: context,
      initialMember: member,
      title: 'Edit Team Member',
      confirmLabel: 'Save & Update',
      onConfirm: (updated) {
        final updatedList = startup.members.map((m) {
          return m.id == member.id ? updated : m;
        }).toList();
        final updatedStartup = startup.copyWith(members: updatedList);
        bloc.add(SaveStartupEvent(updatedStartup, isEditing: true));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.white, size: 20),
                const SizedBox(width: 10),
                Text(
                  'Member "${updated.fullName}" updated successfully!',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }

  void _deleteSingleMemberDirectly(
    BuildContext context,
    StartupEntity startup,
    StartupMemberEntity member,
  ) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove Team Member?'),
        content: Text(
            'Are you sure you want to remove "${member.fullName}" from ${startup.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              final bloc = context.read<StartupsBloc>();
              final updatedList =
                  startup.members.where((m) => m.id != member.id).toList();
              final updatedStartup = startup.copyWith(members: updatedList);
              bloc.add(SaveStartupEvent(updatedStartup, isEditing: true));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Member "${member.fullName}" removed.'),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showMemberFormDialog({
    required BuildContext context,
    StartupMemberEntity? initialMember,
    required String title,
    required String confirmLabel,
    required void Function(StartupMemberEntity) onConfirm,
  }) {
    final nameCtrl = TextEditingController(text: initialMember?.fullName ?? '');
    final roleCtrl = TextEditingController(text: initialMember?.roleTitle ?? '');
    final bioCtrl = TextEditingController(text: initialMember?.bio ?? '');
    bool isCofounder = initialMember?.isCofounder ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: roleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Role Title (e.g. CTO, CFO, Lead AI) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bioCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Brief Experience / Background',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Co-founder Role'),
                    value: isCofounder,
                    activeThumbColor: AppColors.blue,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setModalState(() => isCofounder = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty ||
                          roleCtrl.text.trim().isEmpty) {
                        return;
                      }
                      final member = StartupMemberEntity(
                        id: initialMember?.id ??
                            'mem-${DateTime.now().millisecondsSinceEpoch}',
                        fullName: nameCtrl.text.trim(),
                        roleTitle: roleCtrl.text.trim(),
                        isCofounder: isCofounder,
                        bio: bioCtrl.text.trim().isNotEmpty
                            ? bioCtrl.text.trim()
                            : null,
                      );
                      onConfirm(member);
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      confirmLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Phase 5: Milestones Helpers
  Widget _buildMilestoneTile(BuildContext context, StartupEntity startup, MilestoneEntity milestone) {
    final isDone = milestone.isCompleted;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone ? AppColors.success.withValues(alpha: 0.3) : AppColors.tint,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: isDone ? AppColors.success : AppColors.textMuted,
                  size: 22,
                ),
                onPressed: () {
                  context.read<StartupsBloc>().add(
                        UpdateMilestoneEvent(
                          startupId: startup.id,
                          milestoneId: milestone.id,
                          isCompleted: !isDone,
                          status: !isDone ? 'Completed' : 'Planned',
                        ),
                      );
                },
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      milestone.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDone ? AppColors.textMuted : AppColors.ink,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (milestone.targetDate != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            'Target: ${milestone.targetDate!.toLocal().toIso8601String().split('T').first}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.textMuted),
                onSelected: (val) {
                  if (val == 'edit') {
                    _showEditMilestoneSheet(context, startup, milestone);
                  } else if (val == 'delete') {
                    _confirmDeleteMilestone(context, startup, milestone);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_rounded, size: 18, color: AppColors.navy),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                        SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: AppColors.error)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (milestone.description != null && milestone.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                milestone.description!,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showAddMilestoneSheet(BuildContext context, StartupEntity startup) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    DateTime? selectedDate = DateTime.now().add(const Duration(days: 90));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add Startup Milestone',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: 'Milestone Title *',
                  hintText: 'e.g. Beta Launch, Seed Round, 10k MRR',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 3,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Describe key deliverables, targets, or accomplishments...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                title: Text(
                  selectedDate != null
                      ? 'Target Date: ${selectedDate!.toLocal().toIso8601String().split('T').first}'
                      : 'Pick Target Date',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setSheetState(() => selectedDate = picked);
                    }
                  },
                  child: const Text('Change Date'),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  final title = titleController.text.trim();
                  if (title.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a milestone title')),
                    );
                    return;
                  }
                  context.read<StartupsBloc>().add(
                        AddMilestoneEvent(
                          startupId: startup.id,
                          title: title,
                          description: descController.text.trim().isNotEmpty
                              ? descController.text.trim()
                              : null,
                          targetDate: selectedDate,
                        ),
                      );
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Create Milestone', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditMilestoneSheet(BuildContext context, StartupEntity startup, MilestoneEntity milestone) {
    final titleController = TextEditingController(text: milestone.title);
    final descController = TextEditingController(text: milestone.description ?? '');
    DateTime? selectedDate = milestone.targetDate;
    bool isCompleted = milestone.isCompleted;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit Milestone',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: 'Milestone Title *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 3,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Completed', style: TextStyle(fontWeight: FontWeight.w600)),
                value: isCompleted,
                activeThumbColor: AppColors.success,
                onChanged: (val) => setSheetState(() => isCompleted = val),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                title: Text(
                  selectedDate != null
                      ? 'Target Date: ${selectedDate!.toLocal().toIso8601String().split('T').first}'
                      : 'Pick Target Date',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setSheetState(() => selectedDate = picked);
                    }
                  },
                  child: const Text('Change Date'),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  final title = titleController.text.trim();
                  if (title.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a milestone title')),
                    );
                    return;
                  }
                  context.read<StartupsBloc>().add(
                        UpdateMilestoneEvent(
                          startupId: startup.id,
                          milestoneId: milestone.id,
                          title: title,
                          description: descController.text.trim().isNotEmpty
                              ? descController.text.trim()
                              : null,
                          targetDate: selectedDate,
                          isCompleted: isCompleted,
                          status: isCompleted ? 'Completed' : 'Planned',
                        ),
                      );
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteMilestone(BuildContext context, StartupEntity startup, MilestoneEntity milestone) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Milestone', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete "${milestone.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<StartupsBloc>().add(
                    DeleteMilestoneEvent(
                      startupId: startup.id,
                      milestoneId: milestone.id,
                    ),
                  );
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showPitchDeckModal(BuildContext context, StartupEntity startup) {
    bool isUploading = false;
    String? selectedFileName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppColors.error, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pitch Deck & Data Room',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          startup.pitchDeckUrl != null
                              ? 'Pitch Deck Attached (Private & Authenticated)'
                              : 'No pitch deck uploaded yet',
                          style: TextStyle(
                            fontSize: 12,
                            color: startup.pitchDeckUrl != null
                                ? AppColors.success
                                : AppColors.textSecondary,
                            fontWeight: startup.pitchDeckUrl != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.tint),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Startup Company:',
                          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                        ),
                        Text(
                          startup.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Round & Target:',
                          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                        ),
                        Text(
                          '${startup.fundingRound} - ${startup.targetRaise}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Valuation Cap:',
                          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                        ),
                        Text(
                          startup.valuationCap,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    if (selectedFileName != null) ...[
                      const Divider(height: 18),
                      Row(
                        children: [
                          const Icon(Icons.attach_file_rounded, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              selectedFileName!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (isUploading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Uploading Pitch Deck PDF...',
                          style: TextStyle(fontSize: 13, color: AppColors.navy, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      final result = await FilePicker.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pdf'],
                      );
                      if (result.isNotEmpty) {
                        final platformFile = result.first;
                        final bytes = await platformFile.readAsBytes();
                        final length = bytes.length;
                        if (length > 15 * 1024 * 1024) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('File exceeds 15MB limit. Please upload a smaller PDF.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                          return;
                        }
                        File? fileObj;
                        if (!kIsWeb && platformFile.path != null && platformFile.path!.isNotEmpty) {
                          final candidate = File(platformFile.path!);
                          if (candidate.existsSync()) {
                            fileObj = candidate;
                          }
                        }
                        final fileName = platformFile.name;
                        setModalState(() {
                          isUploading = true;
                          selectedFileName = fileName;
                        });

                        if (!context.mounted) return;
                        context.read<StartupsBloc>().add(
                              UploadPitchDeckEvent(
                                startupId: startup.id,
                                file: fileObj,
                                fileBytes: bytes,
                                fileName: fileName,
                              ),
                            );

                        Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Uploading $fileName...'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      setModalState(() => isUploading = false);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to pick file: $e'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.upload_file_rounded, size: 20),
                  label: Text(
                    startup.pitchDeckUrl != null
                        ? 'Replace Pitch Deck (PDF)'
                        : 'Upload Pitch Deck (PDF)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (startup.pitchDeckUrl != null && startup.pitchDeckUrl!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      if (startup.id.isEmpty || int.tryParse(startup.id) == null) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please save your startup to the database first.'),
                              backgroundColor: AppColors.error,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                        return;
                      }
                      try {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Downloading pitch deck PDF...'),
                              behavior: SnackBarBehavior.floating,
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                        final bytes = await sl<StartupsRepository>().downloadPitchDeckBytes(startup.id);
                        final safeName = startup.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
                        await downloadBytesToDevice(
                          bytes,
                          '${safeName.isNotEmpty ? safeName : 'Startup'}_Pitch_Deck.pdf',
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Pitch deck downloaded successfully!'),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Could not download pitch deck: $e'),
                              backgroundColor: AppColors.error,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('View / Download Pitch Deck'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  final summary =
                      'Startup: ${startup.name}\nTagline: ${startup.tagline}\nRound: ${startup.fundingRound}\nTarget: ${startup.targetRaise}\nValuation Cap: ${startup.valuationCap}\nMRR: ${startup.monthlyRevenue}\nMoM Growth: ${startup.growthRate}';
                  Clipboard.setData(ClipboardData(text: summary));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pitch summary copied to clipboard!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy Pitch Summary'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToWizard(BuildContext context, StartupEntity? current) async {
    final bloc = context.read<StartupsBloc>();
    await Navigator.push<StartupEntity>(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: StartupWizardPage(initialStartup: current),
        ),
      ),
    );
    bloc.add(const LoadMyStartupEvent());
  }

  void _navigateToVerification(
      BuildContext context, StartupEntity startup) async {
    if (startup.id.isEmpty || int.tryParse(startup.id) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete and save your startup in the Startup Wizard first.'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _navigateToWizard(context, startup);
      return;
    }
    final bloc = context.read<StartupsBloc>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: SubmitVerificationPage(startup: startup),
        ),
      ),
    );
    bloc.add(const LoadMyStartupEvent());
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}

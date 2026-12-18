import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/auth.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../home/domain/entities/post.dart';
import 'founder_detail_page.dart';
import 'investor_detail_page.dart';
import '../../data/datasources/investor_matches_mock_data_source.dart';
import '../../domain/entities/investor_match.dart';

class InvestorMatchesPage extends StatelessWidget {
  final bool isInvestor;

  const InvestorMatchesPage({
    super.key,
    this.isInvestor = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final currentUser = authState.user;
        final showFounderMatches = currentUser == null
            ? isInvestor
            : currentUser.role == UserRole.investor;
        final investorMatches = InvestorMatchesMockDataSource.matches;
        final founderMatches = InvestorMatchesMockDataSource.founderMatches;
        final matchCount =
            showFounderMatches ? founderMatches.length : investorMatches.length;

        return Scaffold(
          backgroundColor: AppColors.grayBg,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
              tooltip: 'Back',
            ),
            title: Text(
              showFounderMatches
                  ? 'Recommended Founders'
                  : 'Recommended Investors',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            showFounderMatches
                                ? 'Founders who match your profile'
                                : 'Investors who match your profile',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            showFounderMatches
                                ? '$matchCount founders to explore'
                                : '$matchCount investors to explore',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: matchCount,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (showFounderMatches) {
                            final match = founderMatches[index];
                            return _MatchCard(
                              name: match.name,
                              title: match.role,
                              organization: match.startupName,
                              avatarUrl: match.avatarUrl,
                              matchPercentage: match.matchPercentage,
                              onView: () => _openFounder(context, match),
                            );
                          }

                          final match = investorMatches[index];
                          return _MatchCard(
                            name: match.name,
                            title: match.title,
                            organization: match.organization,
                            avatarAssetPath: match.avatarAssetPath,
                            matchPercentage: match.matchPercentage,
                            onView: () => _openInvestor(context, match),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openInvestor(BuildContext context, InvestorMatch match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvestorDetailScreen(
          investor: RecommendedInvestor(
            id: match.id,
            name: match.name,
            role: '${match.title} · ${match.organization}',
            avatarUrl: '',
            matchPercentage: match.matchPercentage,
          ),
        ),
      ),
    );
  }

  void _openFounder(BuildContext context, RecommendedFounder match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FounderDetailScreen(founder: match),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final String name;
  final String title;
  final String organization;
  final String? avatarUrl;
  final String? avatarAssetPath;
  final int matchPercentage;
  final VoidCallback onView;

  const _MatchCard({
    required this.name,
    required this.title,
    required this.organization,
    required this.matchPercentage,
    required this.onView,
    this.avatarUrl,
    this.avatarAssetPath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildAvatar(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  organization,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$matchPercentage% match',
                    style: const TextStyle(
                      color: AppColors.emeraldText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: onView,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              foregroundColor: AppColors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'View',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl!,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackAvatar(),
        ),
      );
    }

    if (avatarAssetPath != null && avatarAssetPath!.isNotEmpty) {
      return ClipOval(
        child: Image.asset(
          avatarAssetPath!,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackAvatar(),
        ),
      );
    }

    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    return CircleAvatar(
      radius: 27,
      backgroundColor: AppColors.purpleLight,
      child: Text(
        name
            .trim()
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .take(2)
            .map((part) => part[0].toUpperCase())
            .join(),
        style: const TextStyle(
          color: AppColors.primaryPurple,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

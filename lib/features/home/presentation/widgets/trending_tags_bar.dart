import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/feed_bloc.dart';
import '../bloc/feed_event.dart';

class TrendingTagsBar extends StatelessWidget {
  final String selectedTag;

  const TrendingTagsBar({super.key, required this.selectedTag});

  static const List<String> tags = [
    'All',
    '#FinTech',
    '#SeedRound',
    '#AIStartups',
    '#HealthTech',
    '#MENA',
    '#EdTech',
    '#StartupUpdate',
    '#Founders',
  ];

  /// Normalizes tag comparison: trims whitespace, strips one leading '#', compares case-insensitively.
  static bool areTagsEqual(String a, String b) {
    if (a == b) return true;
    final normA = a.trim().replaceFirst(RegExp(r'^#'), '').toLowerCase();
    final normB = b.trim().replaceFirst(RegExp(r'^#'), '').toLowerCase();
    return normA == normB;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            // Trending label
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.trending_up_rounded,
                  color: AppColors.primaryPurple,
                  size: 18,
                ),
                SizedBox(width: 4),
                Text(
                  'Trending',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            // Tags list
            ...tags.map((tag) {
              final isSelected = areTagsEqual(selectedTag, tag);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () {
                    context.read<FeedBloc>().add(SelectTagEvent(tag));
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : AppColors.grayBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryPurple
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color:
                            isSelected ? AppColors.white : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

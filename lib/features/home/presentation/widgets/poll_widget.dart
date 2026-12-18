import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/post.dart';

class PollWidget extends StatefulWidget {
  final Poll poll;
  final Function(int optionId) onVote;
  final bool isVoting;

  const PollWidget({
    super.key,
    required this.poll,
    required this.onVote,
    this.isVoting = false,
  });

  @override
  State<PollWidget> createState() => _PollWidgetState();
}

class _PollWidgetState extends State<PollWidget> {
  int? _selectedOptionId;

  @override
  void didUpdateWidget(covariant PollWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.poll.id != widget.poll.id) {
      _selectedOptionId = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final hasVoted = poll.userVotedOptionId != null;
    final showingResults = hasVoted || poll.isExpired;
    final selectedOptionId =
        poll.userVotedOptionId ?? _selectedOptionId;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grayBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.poll_outlined,
                size: 18,
                color: AppColors.primaryPurple,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  poll.question,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...poll.options.map((option) {
            final isSelected = selectedOptionId == option.id;
            final percentage = poll.totalVotes == 0
                ? 0.0
                : option.percentage != 0 || option.voteCount == 0
                    ? option.percentage
                    : option.voteCount / poll.totalVotes * 100;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: showingResults || widget.isVoting
                    ? null
                    : () => setState(() => _selectedOptionId = option.id),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 48,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : AppColors.borderSlate,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    color: AppColors.white,
                  ),
                  child: Stack(
                    children: [
                      if (showingResults)
                        FractionallySizedBox(
                          widthFactor:
                              (percentage / 100).clamp(0.0, 1.0).toDouble(),
                          child: Container(
                            color: isSelected
                                ? AppColors.primaryPurple.withValues(alpha: 0.15)
                                : AppColors.borderSubtle,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            if (isSelected && !showingResults) ...[
                              const Icon(
                                Icons.radio_button_checked,
                                color: AppColors.primaryPurple,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (isSelected && showingResults) ...[
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primaryPurple,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                option.optionText,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primaryPurple
                                      : AppColors.ink,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (showingResults)
                              Text(
                                '${option.voteCount} · ${percentage.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? AppColors.primaryPurple
                                      : AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  poll.isExpired
                      ? '${poll.totalVotes} votes · Poll ended'
                      : '${poll.totalVotes} total votes',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (!showingResults)
                ElevatedButton(
                  onPressed: selectedOptionId == null || widget.isVoting
                      ? null
                      : () => widget.onVote(selectedOptionId!),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.borderLight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    minimumSize: const Size(70, 36),
                    elevation: 0,
                  ),
                  child: widget.isVoting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Text('Vote'),
                )
              else
                Text(
                  hasVoted ? 'Results' : 'Voting closed',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryPurple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

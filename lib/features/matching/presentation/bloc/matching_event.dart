import 'package:equatable/equatable.dart';

abstract class MatchingEvent extends Equatable {
  const MatchingEvent();

  @override
  List<Object?> get props => [];
}

class LoadRecommendationsEvent extends MatchingEvent {
  final bool isRefresh;
  const LoadRecommendationsEvent({this.isRefresh = false});

  @override
  List<Object?> get props => [isRefresh];
}

class ExpressInterestSwipeEvent extends MatchingEvent {
  final String targetType;
  final int targetId;
  final String? note;

  const ExpressInterestSwipeEvent({
    required this.targetType,
    required this.targetId,
    this.note,
  });

  @override
  List<Object?> get props => [targetType, targetId, note];
}

class LoadMatchesEvent extends MatchingEvent {
  const LoadMatchesEvent();
}

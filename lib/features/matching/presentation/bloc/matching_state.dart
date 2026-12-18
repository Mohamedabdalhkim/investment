import 'package:equatable/equatable.dart';
import '../../domain/entities/matching.dart';

abstract class MatchingState extends Equatable {
  const MatchingState();

  @override
  List<Object?> get props => [];
}

class MatchingInitialState extends MatchingState {}

class MatchingLoadingState extends MatchingState {}

class MatchingLoadedState extends MatchingState {
  final List<Recommendation> recommendations;
  final List<MatchItem> matches;
  final InterestResult? lastInterestResult;

  const MatchingLoadedState({
    required this.recommendations,
    this.matches = const [],
    this.lastInterestResult,
  });

  MatchingLoadedState copyWith({
    List<Recommendation>? recommendations,
    List<MatchItem>? matches,
    InterestResult? lastInterestResult,
  }) {
    return MatchingLoadedState(
      recommendations: recommendations ?? this.recommendations,
      matches: matches ?? this.matches,
      lastInterestResult: lastInterestResult ?? this.lastInterestResult,
    );
  }

  @override
  List<Object?> get props => [recommendations, matches, lastInterestResult];
}

class MatchingErrorState extends MatchingState {
  final String message;

  const MatchingErrorState(this.message);

  @override
  List<Object?> get props => [message];
}

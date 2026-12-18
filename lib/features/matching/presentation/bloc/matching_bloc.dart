import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/create_matching.dart';
import '../../domain/usecases/get_matching.dart';
import '../../domain/usecases/update_matching.dart';
import 'matching_event.dart';
import 'matching_state.dart';

class MatchingBloc extends Bloc<MatchingEvent, MatchingState> {
  final GetRecommendationsUseCase getRecommendationsUseCase;
  final ExpressMatchingInterestUseCase expressMatchingInterestUseCase;
  final GetMatchesUseCase getMatchesUseCase;

  MatchingBloc({
    required this.getRecommendationsUseCase,
    required this.expressMatchingInterestUseCase,
    required this.getMatchesUseCase,
  }) : super(MatchingInitialState()) {
    on<LoadRecommendationsEvent>(_onLoadRecommendations);
    on<ExpressInterestSwipeEvent>(_onExpressInterest);
    on<LoadMatchesEvent>(_onLoadMatches);
  }

  Future<void> _onLoadRecommendations(
    LoadRecommendationsEvent event,
    Emitter<MatchingState> emit,
  ) async {
    if (!event.isRefresh) {
      emit(MatchingLoadingState());
    }

    final recommendationsResult = await getRecommendationsUseCase();
    final matchesResult = await getMatchesUseCase();

    final recs = recommendationsResult.rightOrNull ?? [];
    final matches = matchesResult.rightOrNull ?? [];

    emit(MatchingLoadedState(
      recommendations: recs,
      matches: matches,
    ));
  }

  Future<void> _onExpressInterest(
    ExpressInterestSwipeEvent event,
    Emitter<MatchingState> emit,
  ) async {
    final result = await expressMatchingInterestUseCase(
      targetType: event.targetType,
      targetId: event.targetId,
      note: event.note,
    );

    final interestResult = result.rightOrNull;
    if (interestResult != null) {
      if (state is MatchingLoadedState) {
        final current = state as MatchingLoadedState;
        final updatedRecs = current.recommendations
            .where((r) => r.itemId != event.targetId)
            .toList();

        emit(current.copyWith(
          recommendations: updatedRecs,
          lastInterestResult: interestResult,
        ));
      }
    }
  }

  Future<void> _onLoadMatches(
    LoadMatchesEvent event,
    Emitter<MatchingState> emit,
  ) async {
    final matchesResult = await getMatchesUseCase();
    final matches = matchesResult.rightOrNull;
    if (matches != null && state is MatchingLoadedState) {
      final current = state as MatchingLoadedState;
      emit(current.copyWith(matches: matches));
    }
  }
}

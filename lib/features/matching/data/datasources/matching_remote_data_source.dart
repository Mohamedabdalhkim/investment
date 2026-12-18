import '../models/matching_model.dart';

abstract class MatchingRemoteDataSource {
  Future<List<RecommendationModel>> getRecommendations({
    int page = 1,
    int pageSize = 10,
  });

  Future<InterestResultModel> expressInterest({
    required String targetType,
    required int targetId,
    String? note,
  });

  Future<List<MatchItemModel>> getMatches({
    int page = 1,
    int pageSize = 10,
  });
}

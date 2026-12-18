import '../../../../core/errors/failures.dart';
import '../../../../core/utils/either.dart';
import '../entities/matching.dart';

abstract class MatchingRepository {
  Future<Either<Failure, List<Recommendation>>> getRecommendations({
    int page = 1,
    int pageSize = 10,
  });

  Future<Either<Failure, InterestResult>> expressInterest({
    required String targetType,
    required int targetId,
    String? note,
  });

  Future<Either<Failure, List<MatchItem>>> getMatches({
    int page = 1,
    int pageSize = 10,
  });
}

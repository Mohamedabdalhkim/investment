import '../../../../core/errors/failures.dart';
import '../../../../core/utils/either.dart';
import '../entities/matching.dart';
import '../repositories/matching_repository.dart';

class GetRecommendationsUseCase {
  final MatchingRepository _repository;

  GetRecommendationsUseCase(this._repository);

  Future<Either<Failure, List<Recommendation>>> call({
    int page = 1,
    int pageSize = 10,
  }) {
    return _repository.getRecommendations(page: page, pageSize: pageSize);
  }
}

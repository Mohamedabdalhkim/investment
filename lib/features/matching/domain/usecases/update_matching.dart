import '../../../../core/errors/failures.dart';
import '../../../../core/utils/either.dart';
import '../entities/matching.dart';
import '../repositories/matching_repository.dart';

class GetMatchesUseCase {
  final MatchingRepository _repository;

  GetMatchesUseCase(this._repository);

  Future<Either<Failure, List<MatchItem>>> call({
    int page = 1,
    int pageSize = 10,
  }) {
    return _repository.getMatches(page: page, pageSize: pageSize);
  }
}

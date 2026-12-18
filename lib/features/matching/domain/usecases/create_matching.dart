import '../../../../core/errors/failures.dart';
import '../../../../core/utils/either.dart';
import '../entities/matching.dart';
import '../repositories/matching_repository.dart';

class ExpressMatchingInterestUseCase {
  final MatchingRepository _repository;

  ExpressMatchingInterestUseCase(this._repository);

  Future<Either<Failure, InterestResult>> call({
    required String targetType,
    required int targetId,
    String? note,
  }) {
    return _repository.expressInterest(
      targetType: targetType,
      targetId: targetId,
      note: note,
    );
  }
}

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/either.dart';
import '../../domain/entities/matching.dart';
import '../../domain/repositories/matching_repository.dart';
import '../datasources/matching_remote_data_source.dart';

class MatchingRepositoryImpl implements MatchingRepository {
  final MatchingRemoteDataSource _remoteDataSource;

  MatchingRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, List<Recommendation>>> getRecommendations({
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final items = await _remoteDataSource.getRecommendations(
        page: page,
        pageSize: pageSize,
      );
      return Right(items);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, InterestResult>> expressInterest({
    required String targetType,
    required int targetId,
    String? note,
  }) async {
    try {
      final result = await _remoteDataSource.expressInterest(
        targetType: targetType,
        targetId: targetId,
        note: note,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<MatchItem>>> getMatches({
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final items = await _remoteDataSource.getMatches(
        page: page,
        pageSize: pageSize,
      );
      return Right(items);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

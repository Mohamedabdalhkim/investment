import '../../domain/entities/compare_startup_item.dart';
import '../../domain/entities/explore_founder.dart';
import '../../domain/entities/explore_investor.dart';
import '../../domain/entities/explore_startup.dart';

abstract class ExploreRemoteDataSource {
  Future<List<ExploreStartup>> getStartups({
    String? search,
    int? industryId,
    int? stageId,
    int page = 1,
    int pageSize = 20,
  });

  Future<List<ExploreInvestor>> getInvestors({
    String? search,
    int? industryId,
    int page = 1,
    int pageSize = 20,
  });

  Future<List<ExploreFounder>> getFounders({
    String? search,
    int? industryId,
    int page = 1,
    int pageSize = 20,
  });

  Future<List<CompareStartupItem>> getCompareStartups(List<int> startupIds);

  Future<bool> expressInterest({
    required String targetType,
    required int targetId,
    String? note,
  });

  Future<bool> toggleBookmark(String type, int id);
}

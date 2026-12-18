import '../../domain/entities/founder_analytics.dart';
import '../../domain/entities/investor_analytics.dart';
import '../../domain/entities/startup_analytics.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../datasources/analytics_local_data_source.dart';
import '../datasources/analytics_remote_data_source.dart';

class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final AnalyticsLocalDataSource localDataSource;
  final AnalyticsRemoteDataSource? remoteDataSource;

  AnalyticsRepositoryImpl(this.localDataSource, [this.remoteDataSource]);

  @override
  Future<FounderAnalytics> getFounderAnalytics(String period) async {
    if (remoteDataSource != null) {
      try {
        return await remoteDataSource!.fetchFounderAnalytics(period);
      } catch (_) {}
    }
    return localDataSource.getFounderAnalytics(period);
  }

  @override
  Future<StartupAnalytics> getStartupAnalytics(String period) async {
    if (remoteDataSource != null) {
      try {
        return await remoteDataSource!.fetchStartupAnalytics(period);
      } catch (_) {}
    }
    return localDataSource.getStartupAnalytics(period);
  }

  @override
  Future<InvestorAnalytics> getInvestorAnalytics(String period) async {
    if (remoteDataSource != null) {
      try {
        return await remoteDataSource!.fetchInvestorAnalytics(period);
      } catch (_) {}
    }
    return localDataSource.getInvestorAnalytics(period);
  }
}

import '../models/analytics_model.dart';

abstract class AnalyticsLocalDataSource {
  Future<FounderAnalyticsModel> getFounderAnalytics(String period);
  Future<StartupAnalyticsModel> getStartupAnalytics(String period);
  Future<InvestorAnalyticsModel> getInvestorAnalytics(String period);
}

class AnalyticsLocalDataSourceImpl implements AnalyticsLocalDataSource {
  @override
  Future<FounderAnalyticsModel> getFounderAnalytics(String period) async {
    final sanitizedPeriod = _normalizePeriod(period);

    return FounderAnalyticsModel(
      period: sanitizedPeriod,
      metrics: const [
        AnalyticsMetricModel(
          label: 'Profile Views',
          value: '0',
          change: '0 this period',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Followers',
          value: '0',
          change: '0 this period',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Investor Matches',
          value: '0',
          change: '0 matches',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Messages',
          value: '0',
          change: '0 received',
          isPositive: false,
        ),
      ],
      reputationScore: 84,
      reputationLevel: 'Verified Identity',
      viewsTrend: const [
        AnalyticsChartPointModel(label: 'Sat', value: 0),
        AnalyticsChartPointModel(label: 'Sun', value: 0),
        AnalyticsChartPointModel(label: 'Mon', value: 0),
        AnalyticsChartPointModel(label: 'Tue', value: 0),
        AnalyticsChartPointModel(label: 'Wed', value: 0),
        AnalyticsChartPointModel(label: 'Thu', value: 0),
        AnalyticsChartPointModel(label: 'Fri', value: 0),
      ],
      topPosts: const [],
      recentActivities: const [],
    );
  }

  @override
  Future<StartupAnalyticsModel> getStartupAnalytics(String period) async {
    final sanitizedPeriod = _normalizePeriod(period);

    return StartupAnalyticsModel(
      period: sanitizedPeriod,
      metrics: const [
        AnalyticsMetricModel(
          label: 'MRR',
          value: r'$0',
          change: 'Early stage',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'MoM Growth',
          value: '0%',
          change: 'Awaiting launch data',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Active Users',
          value: '0',
          change: '0 active',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Runway',
          value: '0 Mos',
          change: 'Not recorded',
          isPositive: false,
        ),
      ],
      mrrTrend: const [
        AnalyticsChartPointModel(label: 'Jan', value: 0),
        AnalyticsChartPointModel(label: 'Feb', value: 0),
        AnalyticsChartPointModel(label: 'Mar', value: 0),
        AnalyticsChartPointModel(label: 'Apr', value: 0),
        AnalyticsChartPointModel(label: 'May', value: 0),
        AnalyticsChartPointModel(label: 'Jun', value: 0),
      ],
      investorActivities: const [],
      trafficSources: const [
        {'source': 'Direct', 'percentage': '0%'},
      ],
    );
  }

  @override
  Future<InvestorAnalyticsModel> getInvestorAnalytics(String period) async {
    final sanitizedPeriod = _normalizePeriod(period);

    return InvestorAnalyticsModel(
      period: sanitizedPeriod,
      metrics: const [
        AnalyticsMetricModel(
          label: 'Startups Evaluated',
          value: '0',
          change: '0 this period',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Active Pipeline',
          value: '0',
          change: '0 in DD',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Saved Startups',
          value: '0',
          change: '0 this period',
          isPositive: false,
        ),
        AnalyticsMetricModel(
          label: 'Active Deals',
          value: '0',
          change: '0 term sheets',
          isPositive: false,
        ),
      ],
      reputationScore: 0,
      reputationLevel: 'New Member',
      evaluationsTrend: const [
        AnalyticsChartPointModel(label: 'Jan', value: 0),
        AnalyticsChartPointModel(label: 'Feb', value: 0),
        AnalyticsChartPointModel(label: 'Mar', value: 0),
        AnalyticsChartPointModel(label: 'Apr', value: 0),
        AnalyticsChartPointModel(label: 'May', value: 0),
        AnalyticsChartPointModel(label: 'Jun', value: 0),
      ],
      sectorDistribution: const [
        {'sector': 'General', 'percentage': '0%'},
      ],
      recentActivities: const [],
    );
  }

  String _normalizePeriod(String period) {
    switch (period.toUpperCase().trim()) {
      case '7D':
      case 'WEEK':
        return '7D';
      case '90D':
      case 'QUARTER':
        return '90D';
      default:
        return '30D';
    }
  }
}

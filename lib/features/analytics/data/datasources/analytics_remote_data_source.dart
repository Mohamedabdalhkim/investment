import '../../../../core/network/api_client.dart';
import '../models/analytics_model.dart';

abstract class AnalyticsRemoteDataSource {
  Future<FounderAnalyticsModel> fetchFounderAnalytics(String period);
  Future<StartupAnalyticsModel> fetchStartupAnalytics(String period);
  Future<InvestorAnalyticsModel> fetchInvestorAnalytics(String period);
}

class AnalyticsRemoteDataSourceImpl implements AnalyticsRemoteDataSource {
  final ApiClient apiClient;

  AnalyticsRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<FounderAnalyticsModel> fetchFounderAnalytics(String period) async {
    int views = 0;
    int followers = 0;
    int activeStartups = 0;
    double milestoneRate = 0.0;

    try {
      final res = await apiClient.get('/api/analytics/founder');
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic>) {
        views = (data['profileViewsCount'] as num?)?.toInt() ?? 0;
        followers = (data['totalFollowersCount'] as num?)?.toInt() ?? 0;
        activeStartups = (data['activeStartupsCount'] as num?)?.toInt() ?? 0;
        milestoneRate =
            (data['milestoneCompletionRate'] as num?)?.toDouble() ?? 0.0;
      }
    } catch (_) {}

    return FounderAnalyticsModel(
      period: period,
      metrics: [
        AnalyticsMetricModel(
          label: 'Profile Views',
          value: '$views',
          change: views > 0 ? '+$views total' : 'No views yet',
          isPositive: views > 0,
        ),
        AnalyticsMetricModel(
          label: 'Followers',
          value: '$followers',
          change: followers > 0 ? '+$followers total' : 'No followers yet',
          isPositive: followers > 0,
        ),
        AnalyticsMetricModel(
          label: 'Active Startups',
          value: '$activeStartups',
          change: activeStartups > 0 ? '$activeStartups active' : 'No startups yet',
          isPositive: activeStartups > 0,
        ),
        AnalyticsMetricModel(
          label: 'Milestone Progress',
          value: '${milestoneRate.toInt()}%',
          change: milestoneRate > 0 ? 'On track' : 'No milestones yet',
          isPositive: milestoneRate > 0,
        ),
      ],
      reputationScore: (followers * 5) + (views * 2),
      reputationLevel: activeStartups > 0 ? 'Active Founder' : 'New Member',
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
  Future<StartupAnalyticsModel> fetchStartupAnalytics(String period) async {
    String mrrStr = r'$0';
    String growthRate = '0%';
    String runway = '0 Mos';
    String burnRate = r'$0/mo';

    try {
      final res = await apiClient.get('/api/startups/my');
      final data = res is Map<String, dynamic> ? res['data'] : null;
      final items =
          data is Map<String, dynamic> ? (data['items'] as List<dynamic>?) : null;
      if (items != null && items.isNotEmpty) {
        final first = items.first as Map<String, dynamic>;
        final id = first['id'];
        try {
          final kpisRes = await apiClient.get('/api/startups/$id/kpis');
          final kpisData = kpisRes is Map<String, dynamic> ? kpisRes['data'] : null;
          if (kpisData is List<dynamic> && kpisData.isNotEmpty) {
            for (final k in kpisData) {
              final kmap = k as Map<String, dynamic>;
              final metricName = (kmap['metricName'] as String?)?.toLowerCase() ?? '';
              final currentVal = kmap['currentValue'];
              if (metricName.contains('mrr') || metricName.contains('revenue')) {
                mrrStr = '\$$currentVal';
              } else if (metricName.contains('growth')) {
                growthRate = '$currentVal%';
              } else if (metricName.contains('runway')) {
                runway = '$currentVal Mos';
              }
            }
          }
        } catch (_) {}
      }
    } catch (_) {}

    return StartupAnalyticsModel(
      period: period,
      metrics: [
        AnalyticsMetricModel(
          label: 'MRR',
          value: mrrStr,
          change: mrrStr != r'$0' ? 'From live KPIs' : 'Early stage',
          isPositive: mrrStr != r'$0',
        ),
        AnalyticsMetricModel(
          label: 'MoM Growth',
          value: growthRate,
          change: growthRate != '0%' ? 'Positive growth' : 'Awaiting launch data',
          isPositive: growthRate != '0%',
        ),
        AnalyticsMetricModel(
          label: 'Runway',
          value: runway,
          change: runway != '0 Mos' ? 'Funded' : 'Not recorded',
          isPositive: runway != '0 Mos',
        ),
        AnalyticsMetricModel(
          label: 'Burn Rate',
          value: burnRate,
          change: 'Zero debt',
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
      trafficSources: const [],
    );
  }

  @override
  Future<InvestorAnalyticsModel> fetchInvestorAnalytics(String period) async {
    int matches = 0;
    int deals = 0;
    int portfolio = 0;
    num capital = 0;

    try {
      final res = await apiClient.get('/api/analytics/investor');
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic>) {
        matches = (data['matchedStartupsCount'] as num?)?.toInt() ?? 0;
        deals = (data['activeDealsInPipeline'] as num?)?.toInt() ?? 0;
        portfolio = (data['portfolioInvestmentsCount'] as num?)?.toInt() ?? 0;
        capital = (data['totalCapitalInvested'] as num?) ?? 0;
      }
    } catch (_) {}

    return InvestorAnalyticsModel(
      period: period,
      metrics: [
        AnalyticsMetricModel(
          label: 'Deals in Pipeline',
          value: '$deals',
          change: deals > 0 ? '$deals active' : '0 active',
          isPositive: deals > 0,
        ),
        AnalyticsMetricModel(
          label: 'Matched Startups',
          value: '$matches',
          change: matches > 0 ? '$matches matched' : '0 matched',
          isPositive: matches > 0,
        ),
        AnalyticsMetricModel(
          label: 'Portfolio Cos.',
          value: '$portfolio',
          change: portfolio > 0 ? '$portfolio investments' : 'None yet',
          isPositive: portfolio > 0,
        ),
        AnalyticsMetricModel(
          label: 'Capital Deployed',
          value: '\$$capital',
          change: capital > 0 ? 'Invested' : '\$0 invested',
          isPositive: capital > 0,
        ),
      ],
      reputationScore: (deals * 10) + (portfolio * 25),
      reputationLevel: portfolio > 0 ? 'Active Investor' : 'Accredited Investor',
      evaluationsTrend: const [
        AnalyticsChartPointModel(label: 'Jan', value: 0),
        AnalyticsChartPointModel(label: 'Feb', value: 0),
        AnalyticsChartPointModel(label: 'Mar', value: 0),
        AnalyticsChartPointModel(label: 'Apr', value: 0),
        AnalyticsChartPointModel(label: 'May', value: 0),
        AnalyticsChartPointModel(label: 'Jun', value: 0),
      ],
      sectorDistribution: const [],
      recentActivities: const [],
    );
  }
}

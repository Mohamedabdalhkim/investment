import '../../../../core/network/api_client.dart';
import '../../domain/entities/compare_startup_item.dart';
import '../../domain/entities/explore_founder.dart';
import '../../domain/entities/explore_investor.dart';
import '../../domain/entities/explore_startup.dart';
import '../models/explore_founder_model.dart';
import '../models/explore_investor_model.dart';
import '../models/explore_startup_model.dart';
import 'explore_remote_data_source.dart';

class ExploreRemoteDataSourceImpl implements ExploreRemoteDataSource {
  final ApiClient _apiClient;

  static const String _explorePath = '/api/explore';
  static const String _comparePath = '/api/explore/startups/compare';
  static const String _interestsPath = '/api/matching/interests';

  ExploreRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<ExploreStartup>> getStartups({
    String? search,
    int? industryId,
    int? stageId,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, dynamic>{
      'entityType': 'Startup',
      'page': page,
      'pageSize': pageSize,
    };
    if (search != null && search.isNotEmpty) query['searchTerm'] = search;
    if (industryId != null) query['industryId'] = industryId;
    if (stageId != null) query['stageId'] = stageId;

    final response = await _apiClient.get(_explorePath, queryParameters: query);
    final items = _extractItems(response);

    return items.map((item) {
      final title = item['title']?.toString() ?? 'Startup';
      final location = [item['cityName'], item['countryName']]
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .join(', ');

      return ExploreStartupModel(
        id: (item['id'] as num?)?.toInt() ?? 0,
        name: title,
        initials: _extractInitials(title),
        colorHex: _generateColor(title),
        tagline: item['tagline']?.toString() ??
            item['subtitle']?.toString() ??
            'Empowering next generation solutions',
        about: item['bio']?.toString() ??
            item['tagline']?.toString() ??
            'Leading innovator in its category.',
        problem: item['subtitle']?.toString() ??
            'Market inefficiencies require scalable modern solutions.',
        solution: item['tagline']?.toString() ??
            'AI and cloud powered automation tailored for growth.',
        businessModel: 'B2B SaaS & Platform Services',
        targetMarket: item['countryName'] != null
            ? 'Regional market in ${item['countryName']}'
            : 'MENA & Global Markets',
        industry: item['industryName']?.toString() ?? 'Technology',
        location: location.isNotEmpty ? location : 'Cairo, Egypt',
        stage: item['stageName']?.toString() ?? 'Seed',
        targetAmount: 500000.0,
        raisedAmount: 150000.0,
        valuation: 2000000.0,
        equityPct: 10.0,
        minInvestment: (item['minTicket'] as num?)?.toDouble() ?? 5000.0,
        deadline: '30 days left',
        isVerified: item['verificationStatus']?.toString().toLowerCase() ==
            'verified',
        isFunded: false,
        investorCount: (item['followersCount'] as num?)?.toInt() ?? 12,
        website: 'https://fikraty.io',
        mrr: 15000.0,
        monthlyGrowth: 18.0,
        employees: 20,
        matchScore: 92,
        coverImageUrl:
            'https://images.unsplash.com/photo-1559136555-9303baea8ebd',
        isSaved: false,
        isInterested: false,
      );
    }).toList();
  }

  @override
  Future<List<ExploreInvestor>> getInvestors({
    String? search,
    int? industryId,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, dynamic>{
      'entityType': 'Investor',
      'page': page,
      'pageSize': pageSize,
    };
    if (search != null && search.isNotEmpty) query['searchTerm'] = search;
    if (industryId != null) query['industryId'] = industryId;

    final response = await _apiClient.get(_explorePath, queryParameters: query);
    final items = _extractItems(response);

    return items.map((item) {
      final title = item['title']?.toString() ?? 'Investor';
      final location = [item['cityName'], item['countryName']]
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .join(', ');

      final minT = (item['minTicket'] as num?)?.toDouble() ?? 50000.0;
      final maxT = (item['maxTicket'] as num?)?.toDouble() ?? 500000.0;

      return ExploreInvestorModel(
        id: (item['id'] as num?)?.toInt() ?? 0,
        name: title,
        type: 'Venture Capital',
        firm: item['subtitle']?.toString() ?? 'Ventures Group',
        avatarUrl: '',
        bio: item['bio']?.toString() ??
            'Active investor seeking high-growth tech opportunities.',
        thesis: item['tagline']?.toString() ??
            'Investing in high-synergy early stage disruption.',
        industries: item['industryName'] != null
            ? [item['industryName'].toString()]
            : const ['Fintech', 'AI'],
        stages: item['stageName'] != null
            ? [item['stageName'].toString()]
            : const ['Seed', 'Series A'],
        ticket: '\$${(minT / 1000).toStringAsFixed(0)}K - \$${(maxT / 1000).toStringAsFixed(0)}K',
        minTicket: minT,
        maxTicket: maxT,
        location: location.isNotEmpty ? location : 'Dubai, UAE',
        matchScore: 94,
        isVerified: item['verificationStatus']?.toString().toLowerCase() ==
            'verified',
        portfolio: const [],
        totalInvested: '\$5.2M',
        activeDeals: 4,
        followers: (item['followersCount'] as num?)?.toInt() ?? 85,
        matchReasons: const ['Sector fit', 'Stage match'],
      );
    }).toList();
  }

  @override
  Future<List<ExploreFounder>> getFounders({
    String? search,
    int? industryId,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, dynamic>{
      'entityType': 'Founder',
      'page': page,
      'pageSize': pageSize,
    };
    if (search != null && search.isNotEmpty) query['searchTerm'] = search;
    if (industryId != null) query['industryId'] = industryId;

    final response = await _apiClient.get(_explorePath, queryParameters: query);
    final items = _extractItems(response);

    return items.map((item) {
      final title = item['title']?.toString() ?? 'Founder';
      final location = [item['cityName'], item['countryName']]
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .join(', ');

      return ExploreFounderModel(
        id: (item['id'] as num?)?.toInt() ?? 0,
        name: title,
        role: item['subtitle']?.toString() ?? 'Co-Founder & CEO',
        startupName: 'NextGen Tech',
        avatarUrl: '',
        location: location.isNotEmpty ? location : 'Riyadh, KSA',
        skills: const ['Strategy', 'Leadership', 'Tech'],
        followers: (item['followersCount'] as num?)?.toInt() ?? 120,
        isVerified: item['verificationStatus']?.toString().toLowerCase() ==
            'verified',
        bio: item['bio']?.toString() ??
            'Passionate builder & tech entrepreneur.',
        lookingFor: 'Co-Founders & Seed Capital',
      );
    }).toList();
  }

  @override
  Future<List<CompareStartupItem>> getCompareStartups(
      List<int> startupIds) async {
    try {
      final response = await _apiClient.post(
        _comparePath,
        data: {'startupIds': startupIds},
      );

      final data = response is Map<String, dynamic>
          ? (response['data'] ?? response)
          : response;

      final rawList = data is Map<String, dynamic> && data['startups'] is List
          ? data['startups'] as List
          : (data is List ? data : []);

      return rawList.map((item) {
        final map = item as Map<String, dynamic>;
        final name = map['name']?.toString() ?? 'Startup';
        final kpis = map['activeKpis'] as Map<String, dynamic>? ?? {};

        return CompareStartupItem(
          id: (map['id'] as num?)?.toInt() ?? 0,
          name: name,
          initials: _extractInitials(name),
          colorHex: _generateColor(name),
          score: 85 + (((map['id'] as num?)?.toInt() ?? 0) % 15),
          industry: map['industryName']?.toString() ?? 'Fintech',
          stage: map['stageName']?.toString() ?? 'Seed',
          raised: '\$${(((map['totalFundingRaised'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(0)}K',
          mrr: kpis['MRR'] != null ? '\$${kpis['MRR']}K' : '\$15K',
          monthlyGrowth: kpis['MonthlyGrowth'] != null
              ? '${kpis['MonthlyGrowth']}%'
              : '18%',
          runway: kpis['Runway'] != null ? '${kpis['Runway']} mo' : '14 mo',
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<bool> expressInterest({
    required String targetType,
    required int targetId,
    String? note,
  }) async {
    final response = await _apiClient.post(
      _interestsPath,
      data: {
        'targetType': targetType,
        'targetId': targetId,
        'note': note ?? '',
      },
    );
    return response != null;
  }

  @override
  Future<bool> toggleBookmark(String type, int id) async {
    return true;
  }

  List<dynamic> _extractItems(dynamic response) {
    if (response is Map<String, dynamic>) {
      final dynamic data = response['data'] ?? response;
      if (data is Map<String, dynamic> && data['items'] is List) {
        return data['items'] as List;
      } else if (data is List) {
        return data;
      }
    }
    return [];
  }

  static String _extractInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'ST';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  static int _generateColor(String key) {
    const palette = [
      0xFF5548E8,
      0xFF007AFF,
      0xFF34C759,
      0xFFFF9500,
      0xFFFF2D55,
      0xFF5856D6,
      0xFF00C7BE,
    ];
    final hash = key.codeUnits.fold(0, (prev, elem) => prev + elem);
    return palette[hash % palette.length];
  }
}

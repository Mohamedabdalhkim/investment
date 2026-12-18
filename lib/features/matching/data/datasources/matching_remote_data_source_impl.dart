import '../../../../core/network/api_client.dart';
import '../models/matching_model.dart';
import 'matching_remote_data_source.dart';

class MatchingRemoteDataSourceImpl implements MatchingRemoteDataSource {
  final ApiClient _apiClient;

  static const String _recommendationsPath = '/api/matching/recommendations';
  static const String _interestsPath = '/api/matching/interests';
  static const String _matchesPath = '/api/matching/matches';

  MatchingRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<RecommendationModel>> getRecommendations({
    int page = 1,
    int pageSize = 10,
  }) async {
    final response = await _apiClient.get(
      _recommendationsPath,
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
      },
    );

    final items = _extractItems(response);
    return items
        .map((e) => RecommendationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<InterestResultModel> expressInterest({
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

    final data = response is Map<String, dynamic>
        ? (response['data'] ?? response)
        : response;

    return InterestResultModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<List<MatchItemModel>> getMatches({
    int page = 1,
    int pageSize = 10,
  }) async {
    final response = await _apiClient.get(
      _matchesPath,
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
      },
    );

    final items = _extractItems(response);
    return items
        .map((e) => MatchItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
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
}

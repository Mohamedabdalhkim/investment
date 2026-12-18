import '../../../../core/network/api_client.dart';
import '../models/notification_model.dart';
import 'notifications_remote_data_source.dart';

class NotificationsRemoteDataSourceImpl implements NotificationsRemoteDataSource {
  final ApiClient _apiClient;

  static const String _basePath = '/api/notifications';

  NotificationsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<NotificationModel>> fetchNotifications({
    int page = 1,
    int pageSize = 20,
    bool unreadOnly = false,
  }) async {
    final response = await _apiClient.get(
      _basePath,
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
        'unreadOnly': unreadOnly,
      },
    );

    if (response is Map<String, dynamic>) {
      final dynamic data = response['data'] ?? response;
      if (data is Map<String, dynamic> && data['items'] is List) {
        return (data['items'] as List)
            .map((item) => NotificationModel.fromJson(item as Map<String, dynamic>))
            .toList();
      } else if (data is List) {
        return data
            .map((item) => NotificationModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    }
    return [];
  }

  @override
  Future<void> markAsRead(String id) async {
    await _apiClient.put('$_basePath/$id/read');
  }

  @override
  Future<void> markAllAsRead() async {
    await _apiClient.put('$_basePath/read-all');
  }

  @override
  Future<void> registerFcmToken(String token, {String platform = 'android'}) async {
    await _apiClient.post(
      '$_basePath/devices',
      data: {
        'pushToken': token,
        'platform': platform,
      },
    );
  }
}

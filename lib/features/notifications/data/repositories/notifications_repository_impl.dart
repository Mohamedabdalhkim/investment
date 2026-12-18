import 'dart:async';
import '../../domain/entities/notification_item.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_local_data_source.dart';
import '../datasources/notifications_remote_data_source.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  final NotificationsRemoteDataSource? remoteDataSource;
  final NotificationsLocalDataSource? localDataSource;
  final StreamController<List<NotificationItem>> _notificationsController =
      StreamController<List<NotificationItem>>.broadcast();

  NotificationsRepositoryImpl({
    this.remoteDataSource,
    this.localDataSource,
  });

  @override
  Stream<List<NotificationItem>> get notificationsStream =>
      _notificationsController.stream;

  @override
  Future<List<NotificationItem>> getNotifications() async {
    if (remoteDataSource != null) {
      try {
        final items = await remoteDataSource!.fetchNotifications();
        if (items.isNotEmpty) {
          _notificationsController.add(items);
          return items;
        }
      } catch (_) {
        // Fallback to local data below
      }
    }

    if (localDataSource != null) {
      final items = await localDataSource!.getNotifications();
      _notificationsController.add(items);
      return items;
    }

    return const [];
  }

  @override
  Future<void> markAsRead(String id) async {
    if (remoteDataSource != null) {
      try {
        await remoteDataSource!.markAsRead(id);
      } catch (_) {}
    }
    if (localDataSource != null) {
      await localDataSource!.markAsRead(id);
    }
    await getNotifications();
  }

  @override
  Future<void> markAllAsRead() async {
    if (remoteDataSource != null) {
      try {
        await remoteDataSource!.markAllAsRead();
      } catch (_) {}
    }
    if (localDataSource != null) {
      await localDataSource!.markAllAsRead();
    }
    await getNotifications();
  }

  void dispose() {
    _notificationsController.close();
  }
}

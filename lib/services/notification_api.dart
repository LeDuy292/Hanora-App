import 'api_client.dart';

class NotificationApi {
  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final data = await ApiClient.request('/notifications', auth: true);
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<void> markAsRead(dynamic id) async {
    await ApiClient.request(
      '/notifications/$id/read',
      method: 'POST',
      auth: true,
    );
  }

  static Future<void> markAllAsRead() async {
    await ApiClient.request(
      '/notifications/read-all',
      method: 'POST',
      auth: true,
    );
  }
}

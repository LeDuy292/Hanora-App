import 'api_client.dart';

class DashboardApi {
  /// Fetch dashboard stats and data
  static Future<Map<String, dynamic>?> getDashboardInfo() async {
    return await ApiClient.request(
      '/progress/dashboard',
      method: 'GET',
      auth: true,
    );
  }

  /// Log finished study session
  static Future<Map<String, dynamic>?> logStudySession(double minutesAdded) async {
    return await ApiClient.request(
      '/stats/track-time',
      method: 'POST',
      auth: true,
      body: {
        'minutes': minutesAdded.toInt(),
      },
    );
  }

  /// Update daily target minutes
  static Future<Map<String, dynamic>?> updateDailyGoal(int targetMinutes) async {
    return await ApiClient.request(
      '/progress/goal',
      method: 'PUT',
      auth: true,
      body: {
        'goalMinutes': targetMinutes,
      },
    );
  }

  /// Lấy thông số học tập cá nhân
  static Future<Map<String, dynamic>?> getStatsMe() async {
    return await ApiClient.request(
      '/stats/me',
      method: 'GET',
      auth: true,
    );
  }
}

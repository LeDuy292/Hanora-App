import 'api_client.dart';

class LeaderboardApi {
  /// Lấy danh sách xếp hạng người học
  /// [period] có thể là: "daily", "weekly", "monthly", "global"
  /// [criteria] có thể là: "xp", "streak", "words"
  static Future<Map<String, dynamic>> getLeaderboard({
    String period = 'weekly',
    String criteria = 'default',
  }) async {
    final response = await ApiClient.request(
      '/leaderboard?period=$period&criteria=$criteria',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw Exception('Dữ liệu bảng xếp hạng không hợp lệ.');
  }
}

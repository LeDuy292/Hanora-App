import 'api_client.dart';

class LeaderboardApi {
  /// Lấy danh sách xếp hạng người học
  /// [period] có thể là: "daily", "weekly", "monthly", "global"
  /// [criteria] có thể là: "xp", "streak", "words"
  static Future<List<dynamic>> getLeaderboard({
    String period = 'weekly',
    String criteria = 'default',
  }) async {
    final response = await ApiClient.request(
      '/leaderboard?period=$period&criteria=$criteria',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }
}

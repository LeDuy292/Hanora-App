import 'api_client.dart';

class PracticeApi {
  /// Bắt đầu bài kiểm tra
  static Future<Map<String, dynamic>?> startQuiz({
    int? deckId,
    int count = 10,
    String? mode, // "quiz" or "practice"
  }) async {
    final response = await ApiClient.request(
      '/practice/start',
      method: 'POST',
      auth: true,
      body: {
        'deckId': deckId,
        'count': count,
        'mode': mode ?? 'quiz',
      },
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Nộp câu trả lời cho một câu hỏi
  static Future<Map<String, dynamic>?> submitAnswer({
    required int sessionId,
    required int questionId,
    required String userAnswer,
  }) async {
    final response = await ApiClient.request(
      '/practice/answer',
      method: 'POST',
      auth: true,
      body: {
        'sessionId': sessionId,
        'questionId': questionId,
        'userAnswer': userAnswer,
      },
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Đánh dấu (flag) câu hỏi để xem lại
  static Future<bool> flagQuestion({
    required int sessionId,
    required int questionId,
    required bool isFlagged,
  }) async {
    try {
      await ApiClient.request(
        '/practice/flag',
        method: 'POST',
        auth: true,
        body: {
          'sessionId': sessionId,
          'questionId': questionId,
          'isFlagged': isFlagged,
        },
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Hoàn thành session kiểm tra
  static Future<Map<String, dynamic>?> finishQuiz(int sessionId) async {
    final response = await ApiClient.request(
      '/practice/finish/$sessionId',
      method: 'POST',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Lấy kết quả bài kiểm tra chi tiết
  static Future<Map<String, dynamic>?> getResult(int sessionId) async {
    final response = await ApiClient.request(
      '/practice/result/$sessionId',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Lấy lịch sử tất cả các bài kiểm tra
  static Future<List<dynamic>> getHistory() async {
    final response = await ApiClient.request(
      '/practice/history',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Lấy bài kiểm tra đang làm dở dang (nếu có)
  static Future<Map<String, dynamic>?> getInProgressQuiz() async {
    final response = await ApiClient.request(
      '/practice/in-progress',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }
}

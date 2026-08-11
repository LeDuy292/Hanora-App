import 'api_client.dart';

class ChatApi {
  static Future<List<Map<String, dynamic>>> getSessions() async {
    final data = await ApiClient.request('/chat/sessions', auth: true);
    return _mapList(data);
  }

  static Future<List<Map<String, dynamic>>> getMessages(
    dynamic sessionId,
  ) async {
    final data = await ApiClient.request(
      '/chat/sessions/$sessionId/messages',
      auth: true,
    );
    return _mapList(data);
  }

  static Future<Map<String, dynamic>> createSession({
    String title = 'Hội thoại mới',
  }) async {
    final data = await ApiClient.request(
      '/chat/sessions',
      method: 'POST',
      auth: true,
      body: {'title': title},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<Map<String, dynamic>> sendMessage(
    dynamic sessionId,
    String content, {
    String? activeDocContext,
  }) async {
    final data = await ApiClient.request(
      '/chat/sessions/$sessionId/message',
      method: 'POST',
      auth: true,
      body: {
        'content': content,
        if (activeDocContext != null) 'activeDocContext': activeDocContext,
      },
    );
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<void> renameSession(dynamic sessionId, String title) async {
    await ApiClient.request(
      '/chat/sessions/$sessionId/title',
      method: 'PUT',
      auth: true,
      body: {'title': title},
    );
  }

  static Future<void> pinSession(dynamic sessionId, bool isPinned) async {
    await ApiClient.request(
      '/chat/sessions/$sessionId/pin',
      method: 'PUT',
      auth: true,
      body: {'isPinned': isPinned},
    );
  }

  static Future<void> deleteSession(dynamic sessionId) async {
    await ApiClient.request(
      '/chat/sessions/$sessionId',
      method: 'DELETE',
      auth: true,
    );
  }

  static List<Map<String, dynamic>> _mapList(dynamic data) {
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}

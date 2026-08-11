import 'api_client.dart';

class VocabularyApi {
  /// Tra cứu từ vựng (kiểm tra từ đó có định nghĩa sẵn hoặc trích xuất không)
  static Future<Map<String, dynamic>?> searchWord(String word) async {
    final response = await ApiClient.request(
      '/vocabulary/$word',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Lưu từ vựng vào sổ tay học tập (Notebook)
  static Future<Map<String, dynamic>?> saveToNotebook(
    String word, {
    int? documentId,
    String? customDefinition,
    String? pinyin,
    String? hanViet,
    String? wordType,
    int? pageNumber,
    String? personalNote,
  }) async {
    final response = await ApiClient.request(
      '/vocabulary/$word/save',
      method: 'POST',
      auth: true,
      body: {
        'documentId': documentId,
        'customDefinition': customDefinition,
        'pinyin': pinyin,
        'hanViet': hanViet,
        'wordType': wordType,
        'pageNumber': pageNumber,
        'personalNote': personalNote,
      },
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Lấy danh sách từ vựng trong sổ tay học tập (được quản lý thông qua flashcards)
  static Future<List<dynamic>> getNotebookWords() async {
    final response = await ApiClient.request(
      '/flashcard',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Xóa từ vựng khỏi sổ tay bằng UserVocabulary ID
  static Future<bool> deleteWord(int userVocabularyId, {bool deleteFlashcards = true}) async {
    try {
      await ApiClient.request(
        '/vocabulary/$userVocabularyId',
        method: 'DELETE',
        auth: true,
        body: {
          'deleteFlashcards': deleteFlashcards,
        },
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Xóa nhiều từ vựng cùng lúc (Bulk Delete)
  static Future<bool> bulkDeleteWords(List<int> userVocabularyIds, {bool deleteFlashcards = true}) async {
    try {
      await ApiClient.request(
        '/vocabulary',
        method: 'DELETE',
        auth: true,
        body: {
          'ids': userVocabularyIds,
          'deleteFlashcards': deleteFlashcards,
        },
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Dịch câu văn
  static Future<Map<String, dynamic>?> translateSentence(String text) async {
    final response = await ApiClient.request(
      '/vocabulary/translate-sentence',
      method: 'POST',
      auth: true,
      body: {
        'text': text,
      },
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Trợ lý AI chat học tập
  static Future<String?> aiChat(String message, {String? contextSentence}) async {
    final response = await ApiClient.request(
      '/vocabulary/ai-chat',
      method: 'POST',
      auth: true,
      body: {
        'message': message,
        'contextSentence': contextSentence,
      },
    );
    if (response is Map && response.containsKey('reply')) {
      return response['reply'];
    }
    return null;
  }
}

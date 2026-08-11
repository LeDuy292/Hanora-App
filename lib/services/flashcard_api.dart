import 'api_client.dart';

class FlashcardApi {
  // ==========================================
  // DECK MANAGEMENT (QUẢN LÝ BỘ THẺ)
  // ==========================================

  static Future<List<dynamic>?> getUserDecks({
    String? search,
    String? filter,
    String? sort,
  }) async {
    String q = '';
    if (search != null) q += 'search=$search&';
    if (filter != null) q += 'filter=$filter&';
    if (sort != null) q += 'sort=$sort&';
    if (q.isNotEmpty) q = '?${q.substring(0, q.length - 1)}';

    return await ApiClient.request(
      '/flashcard/decks$q',
      method: 'GET',
      auth: true,
    );
  }

  static Future<List<dynamic>?> getUserFlashcards({int? deckId}) async {
    final queryParams = deckId != null ? '?deckId=$deckId' : '';
    return await ApiClient.request(
      '/flashcard$queryParams',
      method: 'GET',
      auth: true,
    );
  }

  static Future<Map<String, dynamic>?> createDeck(
    String name, {
    String? source,
    int? documentId,
  }) async {
    return await ApiClient.request(
      '/flashcard/decks',
      method: 'POST',
      auth: true,
      body: {'name': name, 'source': source, 'documentId': documentId},
    );
  }

  static Future<Map<String, dynamic>?> updateDeck(
    int id,
    String name,
    String? description,
  ) async {
    return await ApiClient.request(
      '/flashcard/decks/$id',
      method: 'PUT',
      auth: true,
      body: {'name': name, 'description': description},
    );
  }

  static Future<Map<String, dynamic>?> deleteDeck(int id) async {
    return await ApiClient.request(
      '/flashcard/decks/$id',
      method: 'DELETE',
      auth: true,
    );
  }

  static Future<Map<String, dynamic>?> duplicateDeck(int id) async {
    return await ApiClient.request(
      '/flashcard/decks/$id/duplicate',
      method: 'POST',
      auth: true,
    );
  }

  // ==========================================
  // CARD MANAGEMENT (QUẢN LÝ THẺ & TẠO THẺ)
  // ==========================================

  /// Tạo bộ thẻ mới và tự động dịch/thêm từ vựng
  static Future<Map<String, dynamic>?> createFlashcardSet(
    String name,
    String? desc,
    List<String> words,
  ) async {
    return await ApiClient.request(
      '/flashcards', // Endpoint ở Controller là [HttpPost("/api/flashcards")]
      method: 'POST',
      auth: true,
      body: {
        'flashcardName': name,
        'description': desc,
        'listVocabularyIds': words,
      },
    );
  }

  static Future<Map<String, dynamic>?> bulkAddCards({
    int? deckId,
    String? newDeckName,
    String? source,
    int? documentId,
    required List<String> words,
  }) async {
    return await ApiClient.request(
      '/flashcard/decks/bulk-add',
      method: 'POST',
      auth: true,
      body: {
        'deckId': deckId,
        'newDeckName': newDeckName,
        'source': source,
        'documentId': documentId,
        'words': words,
      },
    );
  }

  static Future<Map<String, dynamic>?> removeCard(int id) async {
    return await ApiClient.request(
      '/flashcard/cards/$id',
      method: 'DELETE',
      auth: true,
    );
  }

  // ==========================================
  // SRS REVIEW (CHẾ ĐỘ HỌC LẬT THẺ)
  // ==========================================

  static Future<List<dynamic>?> getReviewCards({int? deckId}) async {
    final queryParams = deckId != null ? '?deckId=$deckId' : '';
    return await ApiClient.request(
      '/flashcard/review$queryParams',
      method: 'GET',
      auth: true,
    );
  }

  static Future<Map<String, dynamic>?> submitReview(
    int flashcardId,
    int result,
    int responseMs,
  ) async {
    return await ApiClient.request(
      '/flashcard/review/$flashcardId',
      method: 'POST',
      auth: true,
      body: {'result': result, 'responseMs': responseMs},
    );
  }

  static Future<Map<String, dynamic>?> completeSession({
    int? deckId,
    required int cardsStudied,
    required int knowCount,
    required bool completedDeck,
    required bool completedWithoutInterruption,
  }) async {
    return await ApiClient.request(
      '/flashcard/session/complete',
      method: 'POST',
      auth: true,
      body: {
        'deckId': deckId,
        'cardsStudied': cardsStudied,
        'knowCount': knowCount,
        'completedDeck': completedDeck,
        'completedWithoutInterruption': completedWithoutInterruption,
      },
    );
  }

  // ==========================================
  // DASHBOARD STATS
  // ==========================================

  static Future<Map<String, dynamic>?> getDashboardStats() async {
    return await ApiClient.request(
      '/flashcard/dashboard',
      method: 'GET',
      auth: true,
    );
  }

  // ==========================================
  // WRITE MODE (CHẾ ĐỘ VIẾT)
  // ==========================================

  static Future<List<dynamic>?> getWriteModeCards({
    int? deckId,
    int count = 10,
  }) async {
    String q = '?count=$count';
    if (deckId != null) q += '&deckId=$deckId';
    return await ApiClient.request(
      '/flashcard/write$q',
      method: 'GET',
      auth: true,
    );
  }

  static Future<Map<String, dynamic>?> submitWriteAnswer(
    int flashcardId,
    String userAnswer,
  ) async {
    return await ApiClient.request(
      '/flashcard/write/$flashcardId',
      method: 'POST',
      auth: true,
      body: {'userAnswer': userAnswer},
    );
  }

  // ==========================================
  // MATCH GAME (TRÒ CHƠI NỐI TỪ)
  // ==========================================

  static Future<Map<String, dynamic>?> startMatchGame({
    int? deckId,
    int cardCount = 8,
  }) async {
    return await ApiClient.request(
      '/flashcard/match/start',
      method: 'POST',
      auth: true,
      body: {'deckId': deckId, 'cardCount': cardCount},
    );
  }

  static Future<Map<String, dynamic>?> submitMatchPair(
    int matchGameId,
    int flashcardId1,
    int flashcardId2,
  ) async {
    return await ApiClient.request(
      '/flashcard/match/$matchGameId/pair',
      method: 'POST',
      auth: true,
      body: {'flashcardId1': flashcardId1, 'flashcardId2': flashcardId2},
    );
  }

  static Future<Map<String, dynamic>?> completeMatchGame(
    int matchGameId,
  ) async {
    return await ApiClient.request(
      '/flashcard/match/$matchGameId/complete',
      method: 'POST',
      auth: true,
    );
  }

  /// Cập nhật trạng thái flashcard
  static Future<Map<String, dynamic>?> updateFlashcardStatus(
    int flashcardId,
    String status,
  ) async {
    return await ApiClient.request(
      '/flashcard/status',
      method: 'POST',
      auth: true,
      body: {'flashcardId': flashcardId, 'status': status},
    );
  }
}

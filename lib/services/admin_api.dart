import 'api_client.dart';

class AdminApi {
  /// Tổng quan admin
  static Future<Map<String, dynamic>?> getOverview() async {
    final response = await ApiClient.request(
      '/admin/overview',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Danh sách người dùng
  static Future<List<dynamic>> getUsers() async {
    final response = await ApiClient.request(
      '/admin/users',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Cập nhật vai trò/trạng thái người dùng
  static Future<bool> updateUser(int userId, Map<String, dynamic> data) async {
    try {
      await ApiClient.request(
        '/admin/users/$userId',
        method: 'PATCH',
        auth: true,
        body: data,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Danh sách tài liệu
  static Future<List<dynamic>> getDocuments() async {
    final response = await ApiClient.request(
      '/admin/documents',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Xóa tài liệu của hệ thống
  static Future<bool> deleteDocument(int documentId) async {
    try {
      await ApiClient.request(
        '/admin/documents/$documentId',
        method: 'DELETE',
        auth: true,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Danh sách từ vựng được quản lý bởi admin
  static Future<List<dynamic>> getVocabulary() async {
    final response = await ApiClient.request(
      '/admin/vocabulary',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Thống kê doanh thu
  static Future<Map<String, dynamic>?> getRevenue() async {
    final response = await ApiClient.request(
      '/admin/revenue',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Thống kê tìm kiếm
  static Future<List<dynamic>> getSearchStats() async {
    final response = await ApiClient.request(
      '/admin/search-stats',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Danh sách duyệt dịch
  static Future<List<dynamic>> getTranslationApprovals() async {
    final response = await ApiClient.request(
      '/admin/translation-approvals',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Cập nhật duyệt dịch
  static Future<bool> updateTranslationApproval(dynamic id, Map<String, dynamic> data) async {
    try {
      await ApiClient.request(
        '/admin/translation-approvals/$id',
        method: 'PATCH',
        auth: true,
        body: data,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Tạo từ vựng mới
  static Future<Map<String, dynamic>?> createVocabulary(Map<String, dynamic> data) async {
    final response = await ApiClient.request(
      '/admin/vocabulary',
      method: 'POST',
      auth: true,
      body: data,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Cập nhật từ vựng
  static Future<bool> updateVocabulary(dynamic id, Map<String, dynamic> data) async {
    try {
      await ApiClient.request(
        '/admin/vocabulary/$id',
        method: 'PATCH',
        auth: true,
        body: data,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Xóa từ vựng
  static Future<bool> deleteVocabulary(dynamic id) async {
    try {
      await ApiClient.request(
        '/admin/vocabulary/$id',
        method: 'DELETE',
        auth: true,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Danh sách báo cáo
  static Future<List<dynamic>> getReports() async {
    final response = await ApiClient.request(
      '/admin/reports',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Cập nhật báo cáo
  static Future<bool> updateReport(dynamic id, Map<String, dynamic> data) async {
    try {
      await ApiClient.request(
        '/admin/reports/$id',
        method: 'PATCH',
        auth: true,
        body: data,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

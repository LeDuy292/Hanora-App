import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'api_client.dart';

class DocumentApi {
  /// Lấy danh sách tài liệu cá nhân
  static Future<List<dynamic>> getMyDocuments() async {
    final response = await ApiClient.request(
      '/documents/my-documents',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Lấy chi tiết tài liệu
  static Future<Map<String, dynamic>?> getDocumentDetail(dynamic longId) async {
    final response = await ApiClient.request(
      '/documents/$longId',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Tải lên tài liệu mới (Web-compatible)
  static Future<bool> uploadDocument(Uint8List fileBytes, String fileName) async {
    final token = await ApiClient.getToken();
    final uri = Uri.parse('${ApiClient.baseUrl}/documents/upload');
    
    final request = http.MultipartRequest('POST', uri);
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    // Determine proper content-type
    String mimeType = 'application/octet-stream';
    final lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.pdf')) {
      mimeType = 'application/pdf';
    } else if (lowerName.endsWith('.png')) {
      mimeType = 'image/png';
    } else if (lowerName.endsWith('.jpg') || lowerName.endsWith('.jpeg')) {
      mimeType = 'image/jpeg';
    } else if (lowerName.endsWith('.docx')) {
      mimeType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }

    final multipartFile = http.MultipartFile.fromBytes(
      'file',
      fileBytes,
      filename: fileName,
      contentType: MediaType.parse(mimeType),
    );
    request.files.add(multipartFile);
    
    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      return false;
    }
  }

  /// Xóa tài liệu
  static Future<bool> deleteDocument(dynamic longId) async {
    try {
      await ApiClient.request(
        '/documents/$longId',
        method: 'DELETE',
        auth: true,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Cập nhật tiến độ đọc
  static Future<void> updateProgress(dynamic longId, int pageNumber) async {
    await ApiClient.request(
      '/documents/$longId/progress',
      method: 'POST',
      auth: true,
      body: {
        'pageNumber': pageNumber,
      },
    );
  }

  /// Lấy danh sách annotations
  static Future<List<dynamic>> getAnnotations(dynamic longId) async {
    final response = await ApiClient.request(
      '/documents/$longId/annotations',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Lưu danh sách annotations
  static Future<void> saveAnnotations(dynamic longId, List<dynamic> annotations) async {
    await ApiClient.request(
      '/documents/$longId/annotations',
      method: 'POST',
      auth: true,
      body: {
        'annotationsJson': jsonEncode(annotations),
      },
    );
  }

  /// Lấy tất cả highlights của user
  static Future<List<dynamic>> getAllHighlights() async {
    final response = await ApiClient.request(
      '/documents/all-highlights',
      method: 'GET',
      auth: true,
    );
    if (response is List) {
      return response;
    }
    return [];
  }

  /// Xuất tài liệu DOCX
  static Future<Map<String, dynamic>?> exportDocx(dynamic longId) async {
    final response = await ApiClient.request(
      '/documents/$longId/export-docx',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  // Use 10.0.2.2 for Android Emulator, localhost for iOS Simulator/Web
  static String get baseUrl {
    if (kIsWeb) {
      return 'https://hanora-website-production.up.railway.app/api';
    }
    // Change this to your production API URL when deploying
    return 'https://hanora-website-production.up.railway.app/api';
  }

  /// Resolve relative upload url to absolute url
  static String resolveUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    // Extract domain root by replacing /api at the end of baseUrl
    final base = baseUrl.endsWith('/api') 
        ? baseUrl.substring(0, baseUrl.length - 4) 
        : baseUrl;
    final formattedPath = path.startsWith('/') ? path : '/$path';
    return '$base$formattedPath';
  }

  static const String _tokenKey = 'hanora-token';

  /// Lấy token từ SharedPreferences
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// Lưu token
  static Future<void> setToken(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    if (token != null && token.isNotEmpty) {
      await prefs.setString(_tokenKey, token);
    } else {
      await prefs.remove(_tokenKey);
    }
  }

  /// Xoá token
  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  /// Hàm chung để gọi API (Tương đương apiRequest bên web)
  static Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool auth = false,
    Map<String, String>? headers,
  }) async {
    final finalHeaders = <String, String>{
      ...?headers,
    };

    if (body != null) {
      finalHeaders['Content-Type'] = 'application/json';
    }

    if (auth) {
      final token = await getToken();
      if (token != null) {
        finalHeaders['Authorization'] = 'Bearer $token';
      }
    }

    final url = Uri.parse('$baseUrl$path');
    http.Response response;

    try {
      switch (method.toUpperCase()) {
        case 'POST':
          response = await http.post(
            url,
            headers: finalHeaders,
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'PUT':
          response = await http.put(
            url,
            headers: finalHeaders,
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'DELETE':
          response = await http.delete(
            url,
            headers: finalHeaders,
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'GET':
        default:
          response = await http.get(url, headers: finalHeaders);
          break;
      }
    } catch (e) {
      throw Exception('Không thể kết nối tới máy chủ. Vui lòng kiểm tra kết nối mạng.');
    }

    // 204 No Content
    if (response.statusCode == 204) {
      return null;
    }

    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = response.body;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 500) {
        throw Exception('Đã có lỗi hệ thống xảy ra phía máy chủ (500). Vui lòng chọn một tên người dùng (username) khác hoặc thử lại sau.');
      }
      String message = 'Đã có lỗi xảy ra. Vui lòng thử lại.';
      if (data is Map) {
        if (data.containsKey('error')) {
          message = data['error'];
        } else if (data.containsKey('errors')) {
          // ASP.NET Core validation errors
          final errors = data['errors'] as Map;
          if (errors.isNotEmpty) {
            message = errors.values.first[0].toString();
          }
        }
      } else if (data is String && data.isNotEmpty) {
        if (data.contains('Exception') || data.contains('at Microsoft') || data.contains('System.')) {
          message = 'Tên tài khoản hoặc email đã tồn tại trong hệ thống. Vui lòng thử lại bằng thông tin khác.';
        } else {
          message = data;
        }
      }
      throw Exception(message);
    }

    return data;
  }
}

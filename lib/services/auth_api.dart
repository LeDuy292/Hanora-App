import 'api_client.dart';

class AuthApi {
  /// Đăng nhập bằng email và mật khẩu
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await ApiClient.request(
      '/auth/login',
      method: 'POST',
      body: {'email': email, 'password': password},
    );

    // Lưu token nếu backend trả về token
    if (response != null && response['token'] != null) {
      await ApiClient.setToken(response['token']);
    }

    return response;
  }

  /// Đăng ký tài khoản mới
  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    final response = await ApiClient.request(
      '/auth/register',
      method: 'POST',
      body: {'username': name, 'email': email, 'password': password},
    );

    if (response != null && response['token'] != null) {
      await ApiClient.setToken(response['token']);
    }

    return response;
  }

  /// Đăng nhập bằng Google
  static Future<Map<String, dynamic>> googleLogin(String googleToken) async {
    final response = await ApiClient.request(
      '/auth/google',
      method: 'POST',
      body: {'idToken': googleToken},
    );

    if (response != null && response['token'] != null) {
      await ApiClient.setToken(response['token']);
    }

    return response;
  }

  /// Lấy người dùng hiện tại từ token để đồng bộ tên và phân quyền.
  static Future<Map<String, dynamic>> getCurrentUser() async {
    final response = await ApiClient.request(
      '/auth/me',
      method: 'GET',
      auth: true,
    );
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw Exception('Dữ liệu người dùng không hợp lệ.');
  }

  /// Đăng xuất
  static Future<void> logout() async {
    // Nếu có API đăng xuất trên server thì gọi ở đây
    // await ApiClient.request('/auth/logout', method: 'POST', auth: true);

    // Xoá token local
    await ApiClient.clearToken();
  }
}

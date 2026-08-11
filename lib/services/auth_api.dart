import 'api_client.dart';

class AuthApi {
  /// Đăng nhập bằng email và mật khẩu
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await ApiClient.request(
      '/auth/login',
      method: 'POST',
      body: {
        'email': email,
        'password': password,
      },
    );
    
    // Lưu token nếu backend trả về token
    if (response != null && response['token'] != null) {
      await ApiClient.setToken(response['token']);
    }
    
    return response;
  }

  /// Đăng ký tài khoản mới
  static Future<Map<String, dynamic>> register(String name, String email, String password) async {
    final response = await ApiClient.request(
      '/auth/register',
      method: 'POST',
      body: {
        'username': name,
        'email': email,
        'password': password,
      },
    );
    
    if (response != null && response['token'] != null) {
      await ApiClient.setToken(response['token']);
    }
    
    return response;
  }

  /// Đăng nhập bằng Google
  static Future<Map<String, dynamic>> googleLogin(String googleToken) async {
    final response = await ApiClient.request(
      '/auth/google-login',
      method: 'POST',
      body: {
        'token': googleToken,
      },
    );
    
    if (response != null && response['token'] != null) {
      await ApiClient.setToken(response['token']);
    }
    
    return response;
  }
  
  /// Đăng xuất
  static Future<void> logout() async {
    // Nếu có API đăng xuất trên server thì gọi ở đây
    // await ApiClient.request('/auth/logout', method: 'POST', auth: true);
    
    // Xoá token local
    await ApiClient.clearToken();
  }
}

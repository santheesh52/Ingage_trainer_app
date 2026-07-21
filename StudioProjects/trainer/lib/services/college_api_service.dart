import 'package:dio/dio.dart';

class CollegeApiService {
  static final Dio _dio = Dio(
    BaseOptions(baseUrl: "http://65.2.123.171/api/"),
  );

  static String? _token;

  // ------------------ Token Login ------------------
  static Future<void> _login() async {
    if (_token != null) return;

    const username = "ingage";
    const password = "Trainer@123";

    try {
      final response = await _dio.post(
        "/token/",
        data: {"username": username, "password": password},
      );

      if (response.statusCode == 200) {
        _token = response.data['access'];
        _dio.options.headers['Authorization'] = 'Bearer $_token';
      } else {
        throw Exception("Login failed");
      }
    } catch (e) {
      throw Exception("Login error: $e");
    }
  }

  // ------------------ GET ALL Colleges ------------------
  static Future<List<dynamic>> getAll({int page = 1, int limit = 1000}) async {
    await _login();

    try {
      final response = await _dio.get(
        "/colleges/",
        queryParameters: {
          "page": page,
          "limit": limit,
        },
      );

      if (response.statusCode == 200) {
        return response.data['results'] ?? [];
      } else {
        throw Exception("Failed to fetch colleges");
      }
    } catch (e) {
      throw Exception("GET error: $e");
    }
  }

  // ------------------ ADD College ------------------
  static Future<Map<String, dynamic>> addCollege(String name) async {
    await _login();

    try {
      final response = await _dio.post(
        "/colleges/",
        data: {"name": name},
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception("Failed to add college: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("POST error: $e");
    }
  }
}

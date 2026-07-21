import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late Dio dio;
  final String baseUrl = "http://65.2.123.171/api";

  ApiClient._internal() {
    _init();
  }

  void _init() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        validateStatus: (status) => true,
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString("accessToken");

          if (token != null && token.isNotEmpty) {
            options.headers["Authorization"] = "Bearer $token";
          }

          print("➡️ REQUEST [${options.method}] ${options.uri}");
          print("Body: ${options.data}");
          print("Headers: ${options.headers}");

          handler.next(options);
        },
        onResponse: (response, handler) {
          print("⬅️ RESPONSE [${response.statusCode}] ${response.requestOptions.uri}");
          print("Data: ${response.data}");
          handler.next(response);
        },
        onError: (DioException error, handler) async {
          final status = error.response?.statusCode;
          if (status == 401) {
            final requestOptions = error.requestOptions;

            // Prevent infinite retry
            if (requestOptions.headers["retry"] == true) {
              return handler.next(error);
            }

            final refreshed = await _refreshToken();
            if (refreshed) {
              final prefs = await SharedPreferences.getInstance();
              final newToken = prefs.getString("accessToken");

              final retryResponse = await dio.request(
                requestOptions.path,
                data: requestOptions.data,
                queryParameters: requestOptions.queryParameters,
                options: Options(
                  method: requestOptions.method,
                  headers: {
                    ...requestOptions.headers,
                    "Authorization": "Bearer $newToken",
                    "retry": true,
                  },
                ),
              );

              return handler.resolve(retryResponse);
            } else {
              // Token refresh failed, clear stored tokens
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  Future<bool> _refreshToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString("refreshToken");

      if (refreshToken == null || refreshToken.isEmpty) return false;

      final response = await dio.post(
        "/token/refresh/",
        data: {"refresh": refreshToken},
      );

      final newAccess = response.data["access"];
      final newRefresh = response.data["refresh"];

      if (newAccess != null) {
        await prefs.setString("accessToken", newAccess);
      }

      if (newRefresh != null) {
        await prefs.setString("refreshToken", newRefresh);
      }

      return true;
    } catch (e) {
      print("Token refresh failed: $e");
      return false;
    }
  }

  // ----------------- Helper methods -----------------
  Future<Map<String, dynamic>> get(String path,
      {Map<String, dynamic>? queryParameters}) async {
    final response = await dio.get(path, queryParameters: queryParameters);
    return response.data;
  }

  Future<Map<String, dynamic>> post(String path,
      {Map<String, dynamic>? body}) async {
    final response = await dio.post(path, data: body);
    return response.data;
  }

}
class CourseMappingService {
  final api = ApiClient();

  Future<Map<String, dynamic>> fetchTrainerMapping(int trainerId) async {
    return await api.get("/course-trainer-mapping/$trainerId/");
  }
}
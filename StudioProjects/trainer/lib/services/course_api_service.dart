// file: lib/utils/course_api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class CourseApiService {
  static const String baseUrl = "http://65.2.123.171/api";

  /// Fetch all courses
  static Future<List<dynamic>> getAll() async {
    final url = Uri.parse("$baseUrl/courses/");
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['results'];
    } else {
      throw Exception("Failed to fetch courses: ${response.statusCode}");
    }
  }
}

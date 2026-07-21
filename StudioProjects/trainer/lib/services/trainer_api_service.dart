import 'dart:convert';
import 'package:http/http.dart' as http;

class TrainerApiService {
  static const String baseUrl = "http://65.2.123.171/api/trainers/";

  // CREATE Trainer
  static Future<Map<String, dynamic>> createTrainer(String name, String mobile) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": name, "mobile": mobile}),
    );
    return jsonDecode(response.body);
  }

  // GET Trainer by ID
  static Future<Map<String, dynamic>> getTrainer(int id) async {
    final response = await http.get(Uri.parse("$baseUrl$id/"));
    return jsonDecode(response.body);
  }

  // GET All Trainers (with pagination)
  static Future<List<dynamic>> getAll({int page = 1, int limit = 10}) async {
    final response = await http.get(
      Uri.parse('$baseUrl?page=$page&limit=$limit'),
      headers: {"Content-Type": "application/json"},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // If API returns 'results', adjust accordingly
      return data['results'] ?? data;
    } else {
      throw Exception('Failed to load trainers');
    }
  }

  // UPDATE Trainer (PUT)
  static Future<Map<String, dynamic>> updateTrainer(int id, String name, String mobile) async {
    final response = await http.put(
      Uri.parse("$baseUrl$id/"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": name, "mobile": mobile}),
    );
    return jsonDecode(response.body);
  }

  // PATCH Trainer (update mobile)
  static Future<Map<String, dynamic>> updateMobile(int id, String mobile) async {
    final response = await http.patch(
      Uri.parse("$baseUrl$id/"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"mobile": mobile}),
    );
    return jsonDecode(response.body);
  }

  // DELETE Trainer
  static Future<bool> deleteTrainer(int id) async {
    final response = await http.delete(Uri.parse("$baseUrl$id/"));
    return response.statusCode == 204;
  }
}

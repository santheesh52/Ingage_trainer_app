import 'package:dio/dio.dart';
import 'api_client.dart';

class TeamLeadService {
  final Dio _dio = ApiClient().dio;

  /// Fetch today's submissions for a specific Team Lead
  /// Returns a List of raw JSON objects
  Future<List<dynamic>> getTodaySubmissions({required String teamLeadId}) async {
    try {
      // Replace with your actual endpoint
      final response = await _dio.get(
        '/session-submissions/',
        queryParameters: {
          'team_lead': teamLeadId,
        },
      );

      if (response.statusCode == 200 && response.data is List) {
        return response.data;
      } else {
        // If API returns a map instead of list
        if (response.data is Map && response.data['results'] != null) {
          return response.data['results'] as List<dynamic>;
        }
        return [];
      }
    } catch (e) {
      print("TeamLeadService.getTodaySubmissions error: $e");
      return [];
    }
  }
}

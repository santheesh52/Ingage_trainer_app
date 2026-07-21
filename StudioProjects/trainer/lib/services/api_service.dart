import 'dart:io';
import 'package:dio/dio.dart';

class ApiService {
  final Dio _dio;
  final String baseUrl;

  ApiService({String? baseUrl})
      : baseUrl = baseUrl ?? 'http://65.2.123.171/api/users',
        _dio = Dio(BaseOptions(
          baseUrl: baseUrl ?? 'http://65.2.123.171/api/users',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
        ));

  Future<Response> uploadFile({
    required File file,
    required Map<String, dynamic> fields,
    required String endpoint, // can be relative (appended) or full URL
    int retries = 2,
  }) async {
    int attempt = 0;
    final String url = endpoint.startsWith('http')
        ? endpoint
        : '${baseUrl}/${endpoint.replaceAll(RegExp(r'^/+'), '')}';

    while (true) {
      try {
        final fileName = file.path.split('/').last;
        final form = FormData.fromMap({
          ...fields,
          'file': await MultipartFile.fromFile(file.path, filename: fileName),
        });

        final resp = await _dio.post(url,
            data: form,
            options: Options(
              headers: {'Accept': 'application/json'},
              contentType: 'multipart/form-data',
            ));

        return resp;
      } catch (e) {
        attempt++;
        if (attempt > retries) rethrow;
        await Future.delayed(Duration(seconds: 2 * attempt));
      }
    }
  }

  Future<Response> uploadMultipleFiles({
    required List<File> files,
    required Map<String, dynamic> fields,
    required String endpoint,
    int retries = 2,
  }) async {
    int attempt = 0;
    final String url = endpoint.startsWith('http')
        ? endpoint
        : '${baseUrl}/${endpoint.replaceAll(RegExp(r'^/+'), '')}';

    while (true) {
      try {
        final map = <String, dynamic>{...fields};
        for (int i = 0; i < files.length; i++) {
          map['file$i'] =
          await MultipartFile.fromFile(files[i].path, filename: files[i].path.split('/').last);
        }
        final form = FormData.fromMap(map);

        final resp = await _dio.post(url,
            data: form,
            options: Options(
              headers: {'Accept': 'application/json'},
              contentType: 'multipart/form-data',
            ));

        return resp;
      } catch (e) {
        attempt++;
        if (attempt > retries) rethrow;
        await Future.delayed(Duration(seconds: 2 * attempt));
      }
    }
  }
}

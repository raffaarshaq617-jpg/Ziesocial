import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  static String formatError(Object error) {
    final raw = error.toString().trim();
    final cleaned = raw.replaceFirst(RegExp(r'^Exception:\s*'), '');
    final lower = cleaned.toLowerCase();

    if (lower.contains('failed to fetch') ||
        lower.contains('clientexception') ||
        lower.contains('socketexception') ||
        lower.contains('connection refused') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable')) {
      return 'Tidak dapat terhubung ke server. Pastikan server lokal (Apache/XAMPP) aktif.';
    }

    return cleaned;
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.body.isEmpty) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {};
      }

      throw Exception('Server tidak mengembalikan respons.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception('Respons server bukan format JSON yang valid.');
    }

    if (decoded is List) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'data': decoded};
      }
    }

    if (decoded is! Map) {
      throw Exception('Respons server tidak valid.');
    }

    final data = Map<String, dynamic>.from(decoded);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    throw Exception(
      data['message']?.toString() ?? 'Terjadi kesalahan pada server.',
    );
  }

  Map<String, String> _getHeaders(String url, Map<String, String>? headers) {
    final result = <String, String>{
      ...(headers ?? {}),
    };
    if (url.contains('ngrok')) {
      result['ngrok-skip-browser-warning'] = 'true';
    }
    return result;
  }

  Map<String, String> _postHeaders(String url, Map<String, String>? headers) {
    final result = <String, String>{
      'Content-Type': 'application/json',
      ...(headers ?? {}),
    };
    if (url.contains('ngrok')) {
      result['ngrok-skip-browser-warning'] = 'true';
    }
    return result;
  }

  Future<Map<String, dynamic>> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final response = await http.get(
      Uri.parse(url),
      headers: _getHeaders(url, headers),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String url, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final response = await http.post(
      Uri.parse(url),
      headers: _postHeaders(url, headers),
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> upload(
    String url, {
    String? filePath,
    List<int>? fileBytes,
    String? filename,
    required String fieldName,
    Map<String, String>? fields,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(url));
    if (url.contains('ngrok')) {
      request.headers['ngrok-skip-browser-warning'] = 'true';
    }

    if (fileBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fieldName,
          fileBytes,
          filename: filename ?? 'upload.jpg',
        ),
      );
    } else if (filePath != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          fieldName,
          filePath,
        ),
      );
    } else {
      throw Exception('Harus menyertakan filePath atau fileBytes.');
    }

    if (fields != null) {
      request.fields.addAll(fields);
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    return _handleResponse(response);
  }
}


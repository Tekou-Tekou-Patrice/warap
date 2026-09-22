import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class Api {
  final String base = const String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8005',
  );

  Uri uri(String path) => Uri.parse('$base$path');

  Future<dynamic> get(String path) async {
    final response = await http.get(uri(path));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Erreur serveur (${response.statusCode})');
    }
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> getProfile(String userId) async {
    try {
      final result = await get('/api/profils/utilisateur/$userId');
      if (result is Map<String, dynamic>) return result;
      throw const FormatException('Réponse profil invalide');
    } catch (profileError) {
      try {
        final user = await get('/api/users/$userId');
        final embedded = user is Map<String, dynamic> ? user['profil'] : null;
        if (embedded is Map<String, dynamic>) return embedded;
      } catch (_) {
        // Preserve the original profile request error below.
      }
      rethrow;
    }
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final response = await http.post(
      uri(path),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response.body, 'Requête refusée'));
    }

    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final response = await http.put(
      uri(path),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response.body, 'Modification refusée'));
    }

    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  Future<void> delete(String path) async {
    final response = await http.delete(uri(path));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response.body, 'Suppression refusée'));
    }
  }

  String _errorMessage(String body, String fallback) {
    if (body.trim().isEmpty) return fallback;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message =
            decoded['message'] ?? decoded['error'] ?? decoded['detail'];
        if (message != null && message.toString().trim().isNotEmpty) {
          return message.toString();
        }
      }
    } catch (_) {
      // The backend may return plain text.
    }
    return body;
  }

  Future<String> uploadMedia(XFile file, String type) async {
    final originalName = file.name.trim();
    final hasExtension =
        originalName.contains('.') && !originalName.endsWith('.');
    final fallbackExtension = type == 'VIDEO' ? 'mp4' : 'jpg';
    final filename = hasExtension
        ? originalName
        : '${originalName.isEmpty ? 'media' : originalName}.$fallbackExtension';
    final request = http.MultipartRequest('POST', uri('/api/media/upload'))
      ..fields['type'] = type
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          await file.readAsBytes(),
          filename: filename,
        ),
      );

    final response = await request.send();
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body.isEmpty
            ? response.statusCode == 413
                  ? 'Le fichier est trop volumineux. La taille maximale est de 100 Mo.'
                  : 'Upload du média refusé'
            : body,
      );
    }
    final result = jsonDecode(body) as Map<String, dynamic>;
    return result['url'] as String;
  }

  String resolveMediaUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    return '$base${url.startsWith('/') ? url : '/$url'}';
  }

  Uri webSocketUri(String path) {
    final baseUri = Uri.parse(base);
    final scheme = baseUri.scheme == 'https' ? 'wss' : 'ws';
    return baseUri.replace(
      scheme: scheme,
      path: path,
      query: null,
      fragment: null,
    );
  }

  String platformHint() {
    if (kIsWeb) return 'Chrome utilise http://localhost:8005';
    return 'Android utilise http://10.0.2.2:8005';
  }
}

final api = Api();

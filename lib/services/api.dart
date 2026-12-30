import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'connection_status.dart';

class MediaUploadResult {
  const MediaUploadResult({required this.url, required this.videoTrimmed});

  final String url;
  final bool videoTrimmed;
}

class Api {
  Api({
    String? baseUrl,
    http.Client? client,
    Future<bool> Function()? internetAccessCheck,
  }) : base =
           baseUrl ??
           const String.fromEnvironment(
             'API_URL',
             defaultValue: kDebugMode
                 ? (kIsWeb ? 'http://localhost:8005' : 'http://10.0.2.2:8005')
                 : 'https://warap-onescompany.duckdns.org',
           ),
       _client = client ?? http.Client(),
       _internetAccessCheck =
           internetAccessCheck ?? _defaultInternetAccessCheck;

  final String base;
  final http.Client _client;
  final Future<bool> Function() _internetAccessCheck;

  Uri uri(String path) => Uri.parse('$base$path');

  static const _requestTimeout = Duration(seconds: 8);
  static const _internetCheckTimeout = Duration(seconds: 4);
  static const _cachePrefix = 'api_cache_v1:';

  final connectionIssue = ValueNotifier(ConnectionIssue.none);
  Future<SharedPreferences>? _preferences;

  Future<dynamic> get(
    String path, {
    String? walletPassword,
    bool cache = false,
    Map<String, String> extraHeaders = const {},
  }) async {
    final headers = <String, String>{...extraHeaders};
    if (walletPassword != null) headers['X-Wallet-Password'] = walletPassword;
    late final http.Response response;
    try {
      response = await _client
          .get(uri(path), headers: headers)
          .timeout(_requestTimeout);
    } catch (error) {
      await _recordConnectionFailure(error);
      if (cache && walletPassword == null) {
        final cached = await _readCache(path);
        if (cached.exists) return cached.value;
      }
      rethrow;
    }
    connectionIssue.value = ConnectionIssue.none;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 500) {
        connectionIssue.value = ConnectionIssue.serverUnavailable;
        if (cache && walletPassword == null) {
          final cached = await _readCache(path);
          if (cached.exists) return cached.value;
        }
      }
      throw Exception(
        _errorMessage(response.body, 'Erreur serveur (${response.statusCode})'),
      );
    }
    final result = jsonDecode(response.body);
    if (cache && walletPassword == null) await _writeCache(path, result);
    return result;
  }

  Future<Map<String, dynamic>> getProfile(
    String userId, {
    bool cache = false,
  }) async {
    try {
      final result = await get(
        '/api/profils/utilisateur/$userId',
        cache: cache,
      );
      if (result is Map<String, dynamic>) return result;
      throw const FormatException('Réponse profil invalide');
    } catch (profileError) {
      try {
        final user = await get('/api/users/$userId', cache: cache);
        final embedded = user is Map<String, dynamic> ? user['profil'] : null;
        if (embedded is Map<String, dynamic>) return embedded;
      } catch (_) {
        // Preserve the original profile request error below.
      }
      rethrow;
    }
  }

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    String? walletPassword,
    Map<String, String> extraHeaders = const {},
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ...extraHeaders,
    };
    if (walletPassword != null) headers['X-Wallet-Password'] = walletPassword;
    late final http.Response response;
    try {
      response = await _client
          .post(uri(path), headers: headers, body: jsonEncode(body))
          .timeout(_requestTimeout);
    } catch (error) {
      await _recordConnectionFailure(error);
      rethrow;
    }
    connectionIssue.value = ConnectionIssue.none;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 500) {
        connectionIssue.value = ConnectionIssue.serverUnavailable;
      }
      throw Exception(_errorMessage(response.body, 'Requête refusée'));
    }

    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  Future<dynamic> put(
    String path,
    Map<String, dynamic> body, {
    String? walletPassword,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (walletPassword != null) headers['X-Wallet-Password'] = walletPassword;
    late final http.Response response;
    try {
      response = await _client
          .put(uri(path), headers: headers, body: jsonEncode(body))
          .timeout(_requestTimeout);
    } catch (error) {
      await _recordConnectionFailure(error);
      rethrow;
    }
    connectionIssue.value = ConnectionIssue.none;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 500) {
        connectionIssue.value = ConnectionIssue.serverUnavailable;
      }
      throw Exception(_errorMessage(response.body, 'Modification refusée'));
    }

    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  Future<void> delete(String path, {String? walletPassword}) async {
    final headers = <String, String>{};
    if (walletPassword != null) headers['X-Wallet-Password'] = walletPassword;
    late final http.Response response;
    try {
      response = await _client
          .delete(uri(path), headers: headers)
          .timeout(_requestTimeout);
    } catch (error) {
      await _recordConnectionFailure(error);
      rethrow;
    }
    connectionIssue.value = ConnectionIssue.none;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 500) {
        connectionIssue.value = ConnectionIssue.serverUnavailable;
      }
      throw Exception(_errorMessage(response.body, 'Suppression refusée'));
    }
  }

  Future<void> _recordConnectionFailure(Object error) async {
    if (error is! http.ClientException && error is! TimeoutException) return;
    try {
      final hasInternet = await _internetAccessCheck().timeout(
        _internetCheckTimeout,
      );
      connectionIssue.value = hasInternet
          ? ConnectionIssue.serverUnavailable
          : ConnectionIssue.noInternet;
    } on TimeoutException {
      connectionIssue.value = ConnectionIssue.serverUnavailable;
    } catch (checkError, stackTrace) {
      developer.log(
        'Could not determine internet connectivity',
        error: checkError,
        stackTrace: stackTrace,
      );
      connectionIssue.value = ConnectionIssue.serverUnavailable;
    }
  }

  static Future<bool> _defaultInternetAccessCheck() =>
      InternetConnection().hasInternetAccess;

  Future<SharedPreferences> get _prefs =>
      _preferences ??= SharedPreferences.getInstance();

  String _cacheKey(String path) =>
      '$_cachePrefix${Uri.encodeComponent('$base$path')}';

  Future<_CachedResponse> _readCache(String path) async {
    try {
      final raw = (await _prefs).getString(_cacheKey(path));
      if (raw == null) return const _CachedResponse.missing();
      return _CachedResponse(jsonDecode(raw));
    } on FormatException catch (error, stackTrace) {
      developer.log(
        'Ignoring invalid cached response for $path',
        error: error,
        stackTrace: stackTrace,
      );
      await (await _prefs).remove(_cacheKey(path));
      return const _CachedResponse.missing();
    } catch (error, stackTrace) {
      developer.log(
        'Could not read cached response for $path',
        error: error,
        stackTrace: stackTrace,
      );
      return const _CachedResponse.missing();
    }
  }

  Future<void> _writeCache(String path, dynamic value) async {
    try {
      await (await _prefs).setString(_cacheKey(path), jsonEncode(value));
    } catch (error, stackTrace) {
      developer.log(
        'Could not save cached response for $path',
        error: error,
        stackTrace: stackTrace,
      );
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

  Future<MediaUploadResult> uploadMedia(
    XFile file,
    String type, {
    String? userId,
  }) async {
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
    if (userId != null) request.fields['userId'] = userId;

    late final http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(_requestTimeout);
    } catch (error) {
      await _recordConnectionFailure(error);
      rethrow;
    }
    connectionIssue.value = ConnectionIssue.none;
    late final String body;
    try {
      body = await response.stream.bytesToString().timeout(_requestTimeout);
    } catch (error) {
      await _recordConnectionFailure(error);
      rethrow;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 500) {
        connectionIssue.value = ConnectionIssue.serverUnavailable;
      }
      throw Exception(
        body.isEmpty
            ? response.statusCode == 413
                  ? 'Le fichier est trop volumineux. La taille maximale est de 100 Mo.'
                  : 'Upload du média refusé'
            : body,
      );
    }
    final result = jsonDecode(body) as Map<String, dynamic>;
    final url = result['url'];
    if (url is! String || url.isEmpty) {
      throw const FormatException('Réponse d’envoi du média invalide');
    }
    return MediaUploadResult(
      url: url,
      videoTrimmed: result['videoTrimmed'] == true,
    );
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

class _CachedResponse {
  const _CachedResponse(this.value) : exists = true;
  const _CachedResponse.missing() : value = null, exists = false;

  final dynamic value;
  final bool exists;
}

final api = Api();

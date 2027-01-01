import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:quibspace/core/constants/storage_keys.dart';
import 'package:quibspace/core/utils/app_error_logger.dart';

class AccountSession {
  const AccountSession({
    required this.token,
    required this.userId,
    required this.name,
    required this.isPro,
    required this.googleSubjectId,
    this.email,
    this.avatarUrl,
  });

  final String token;
  final String userId;
  final String name;
  final bool isPro;
  final String googleSubjectId;
  final String? email;
  final String? avatarUrl;

  factory AccountSession.fromJson(Map<String, dynamic> json) => AccountSession(
    token: json['token'] as String,
    userId: json['user_id'].toString(),
    name: json['name'] as String,
    isPro: json['is_pro'] as bool,
    googleSubjectId: json['google_id'] as String,
    email: json['email'] as String?,
    avatarUrl: json['avatar_url'] as String?,
  );

  AccountSession withToken(String value) => AccountSession(
    token: value,
    userId: userId,
    name: name,
    isPro: isPro,
    googleSubjectId: googleSubjectId,
    email: email,
    avatarUrl: avatarUrl,
  );

  Map<String, Object?> toJson() => {
    'token': token,
    'user_id': userId,
    'name': name,
    'is_pro': isPro,
    'google_id': googleSubjectId,
    'email': email,
    'avatar_url': avatarUrl,
  };
}

/// A failed API call with a message that is safe to show to the user.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LaravelAuthApi {
  LaravelAuthApi({Dio? dio, FlutterSecureStorage? secureStorage})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              headers: {'Accept': 'application/json'},
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
            ),
          ),
      _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _sessionStorageKey = StorageKeys.accountSession;
  static Future<void>? _googleInitialization;

  final Dio _dio;
  final FlutterSecureStorage _secureStorage;

  String get _baseUrl {
    final value = dotenv.env['API_BASE_URL']?.trim();
    if (value == null || value.isEmpty) {
      throw const ApiException(
        'Cloud services are not configured right now. Please try again later.',
      );
    }
    return value.replaceFirst(RegExp(r'/+$'), '');
  }

  Future<AccountSession?> restoreSession() async {
    final value = await _secureStorage.read(key: _sessionStorageKey);
    if (value == null) return null;
    final session = AccountSession.fromJson(
      jsonDecode(value) as Map<String, dynamic>,
    );
    return session;
  }

  Future<AccountSession> signInWithGoogle() async {
    final clientId = dotenv.env['GOOGLE_SERVER_CLIENT_ID_WEB']?.trim();
    if (clientId == null || clientId.isEmpty) {
      throw const ApiException(
        'Google Sign-In is not configured right now. Please try again later.',
      );
    }

    _googleInitialization ??= GoogleSignIn.instance
        .initialize(serverClientId: clientId)
        .catchError((Object e) {
          _googleInitialization = null;
          throw e;
        });
    await _googleInitialization;

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google did not return an ID token.');
    }

    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl/api/auth/google',
        data: {'id_token': idToken},
      );
    } on DioException catch (e) {
      throw ApiException(_describe(e));
    }
    final session = AccountSession.fromJson(response.data!);
    await _storeSession(session);
    return session;
  }

  Future<AccountSession> refreshAccount(AccountSession session) async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/api/me',
        options: _authorized(session),
      );
    } on DioException catch (e) {
      throw ApiException(_describe(e));
    }
    final user = response.data!['user'] as Map<String, dynamic>;
    final refreshed = AccountSession(
      token: session.token,
      userId: user['id'].toString(),
      name: user['name'] as String,
      email: user['email'] as String?,
      avatarUrl: user['avatar_url'] as String?,
      isPro: user['is_pro'] as bool,
      googleSubjectId: user['google_id'] as String,
    );
    await _storeSession(refreshed);
    return refreshed;
  }

  Future<Map<String, dynamic>> syncData(
    AccountSession session,
    Map<String, dynamic> data,
  ) async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl/api/sync',
        data: {'data': data},
        options: _authorized(session),
      );
    } on DioException catch (e) {
      throw ApiException(_describe(e));
    }
    return response.data!['data'] as Map<String, dynamic>;
  }

  Future<void> signOut(AccountSession session) async {
    try {
      await _dio.post<void>(
        '$_baseUrl/api/logout',
        options: _authorized(session),
      );
    } finally {
      await _secureStorage.delete(key: _sessionStorageKey);
      await GoogleSignIn.instance.signOut();
    }
  }

  /// Turns a failed request into a safe, user-friendly message in release mode.
  /// In debug mode, logs the status, server payload, and Dio details and
  /// includes a `[DEBUG]` suffix so issues can be tracked easily.
  String _describe(DioException e) {
    final status = e.response?.statusCode;
    final String safeMessage;
    if (status == 401) {
      safeMessage = 'Your session has expired. Sign out and sign in again.';
    } else if (status == 403) {
      safeMessage = 'You do not have access to do that right now.';
    } else if (status == 404) {
      safeMessage = 'The requested service could not be found.';
    } else if (status == 422) {
      safeMessage =
          'Some account details could not be accepted. Please try again.';
    } else if (status == 429) {
      safeMessage =
          'Too many attempts right now. Please wait a moment and try again.';
    } else if (status != null && status >= 500) {
      safeMessage =
          'The server is temporarily unavailable. Please try again later.';
    } else if (status != null) {
      safeMessage = 'Something went wrong. Please try again.';
    } else {
      safeMessage =
          'Could not connect to the server. Check your internet connection and try again.';
    }

    final debugDetail =
        'status=$status, type=${e.type.name}, uri=${e.requestOptions.uri}, '
        'error=${e.error}, message=${e.message}, body=${e.response?.data}';
    return formatUserError(
      safeMessage,
      debugDetail,
      context: 'LaravelAuthApi',
      stackTrace: e.stackTrace,
    );
  }

  Options _authorized(AccountSession session) =>
      Options(headers: {'Authorization': 'Bearer ${session.token}'});

  Future<void> _storeSession(AccountSession session) {
    return _secureStorage.write(
      key: _sessionStorageKey,
      value: jsonEncode(session.toJson()),
    );
  }
}

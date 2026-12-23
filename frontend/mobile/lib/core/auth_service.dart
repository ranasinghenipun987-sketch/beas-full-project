import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'config.dart';

/// Appwrite email/password authentication with 10-minute JWT caching.
class AuthService {
  AuthService() {
    _client = Client()
        .setEndpoint(AppConfig.appwriteEndpoint)
        .setProject(AppConfig.appwriteProjectId);
    _account = Account(_client);
  }

  late final Client _client;
  late final Account _account;
  static const _storage = FlutterSecureStorage();
  static const _pendingDonorKey = 'beas_pending_donor';

  String? _cachedJwt;
  DateTime? _jwtExpiresAt;

  Future<void> _clearStaleSession() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (_) {
      // Ignore if no active session exists
    }
    _cachedJwt = null;
    _jwtExpiresAt = null;
  }

  Future<models.User> signIn(String email, String password) async {
    await _clearStaleSession();
    await _account.createEmailPasswordSession(email: email, password: password);
    return _account.get();
  }

  Future<models.User> signUp(String email, String password, {String? name}) async {
    await _clearStaleSession();
    // UUID IDs preserve compatibility with the BEAS PostgreSQL UUID foreign keys.
    await _account.create(
      userId: const Uuid().v4(),
      email: email,
      password: password,
      name: name,
    );
    await _account.createEmailPasswordSession(email: email, password: password);
    return _account.get();
  }

  /// Appwrite JWTs last 15 minutes; cache locally for 10 minutes to avoid rate limits.
  Future<String?> get token async {
    if (_cachedJwt != null &&
        _jwtExpiresAt != null &&
        DateTime.now().isBefore(_jwtExpiresAt!)) {
      return _cachedJwt;
    }
    try {
      final jwt = await _account.createJWT();
      _cachedJwt = jwt.jwt;
      _jwtExpiresAt = DateTime.now().add(const Duration(minutes: 10));
      return _cachedJwt;
    } catch (_) {
      return null;
    }
  }

  Future<void> savePendingDonor(Map<String, dynamic> profile) =>
      _storage.write(key: _pendingDonorKey, value: jsonEncode(profile));

  Future<Map<String, dynamic>?> getPendingDonor() async {
    final value = await _storage.read(key: _pendingDonorKey);
    return value == null ? null : Map<String, dynamic>.from(jsonDecode(value));
  }

  Future<void> clearPendingDonor() => _storage.delete(key: _pendingDonorKey);

  Future<void> signOut() async {
    await _clearStaleSession();
    await _storage.delete(key: _pendingDonorKey);
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'config.dart';

class ApiClient {
  ApiClient({AuthService? auth, http.Client? client}) : _auth = auth ?? AuthService(), _client = client ?? http.Client();
  final AuthService _auth;
  final http.Client _client;

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send('POST', path, body);
  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) => _send('PATCH', path, body);
  Future<dynamic> put(String path, [Map<String, dynamic>? body]) => _send('PUT', path, body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path, [Map<String, dynamic>? body]) async {
    final token = await _auth.token;
    if (token == null) throw Exception('Please sign in again.');
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final headers = {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
    late http.Response response;
    switch (method) {
      case 'GET': response = await _client.get(uri, headers: headers); break;
      case 'POST': response = await _client.post(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'PATCH': response = await _client.patch(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'PUT': response = await _client.put(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'DELETE': response = await _client.delete(uri, headers: headers); break;
      default: throw UnsupportedError(method);
    }
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map ? (decoded['error']?['message'] ?? decoded['detail'] ?? 'Request failed') : 'Request failed';
      throw Exception(message.toString());
    }
    return decoded;
  }
}

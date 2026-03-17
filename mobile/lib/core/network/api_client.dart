import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/app_models.dart';
import '../storage/session_storage.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthenticationRequiredException extends ApiException {
  AuthenticationRequiredException(super.message) : super(statusCode: 401);
}

class ApiClient {
  ApiClient({
    required SessionStorage storage,
    required String? accessToken,
    required String? refreshCookie,
    String? baseUrl,
    http.Client? client,
  })  : _storage = storage,
        _accessToken = accessToken,
        _refreshCookie = refreshCookie,
        _baseUrl = AppConfig.normalizeApiBaseUrl(baseUrl) ?? AppConfig.defaultApiBaseUrl,
        _client = client ?? http.Client();

  final SessionStorage _storage;
  final http.Client _client;

  String? _accessToken;
  String? _refreshCookie;
  String _baseUrl;

  String? get accessToken => _accessToken;
  String? get refreshCookie => _refreshCookie;
  String get baseUrl => _baseUrl;
  bool get hasSession => (_accessToken?.isNotEmpty ?? false) || (_refreshCookie?.isNotEmpty ?? false);

  Future<void> setBaseUrl(String baseUrl) async {
    final normalized = AppConfig.normalizeApiBaseUrl(baseUrl);
    if (normalized == null) {
      throw ApiException('Enter a valid backend URL.');
    }

    _baseUrl = normalized;
    await _storage.writeApiBaseUrl(_baseUrl);
  }

  Future<String> ensureReachableBaseUrl({String? preferredBaseUrl}) async {
    final reachable = await _findReachableBaseUrl(preferredBaseUrl: preferredBaseUrl);
    if (reachable != null) {
      await setBaseUrl(reachable);
    }
    return _baseUrl;
  }

  Future<String> redetectBaseUrl() async {
    await _storage.writeApiBaseUrl(null);
    final reachable = await _findReachableBaseUrl();
    if (reachable == null) {
      throw ApiException(
        'Could not find a reachable backend automatically. Keep the backend running, stay on the same Wi-Fi, or enter a LAN URL manually.',
      );
    }

    await setBaseUrl(reachable);
    return _baseUrl;
  }

  Future<String> useCustomBaseUrl(String baseUrl) async {
    final normalized = AppConfig.normalizeApiBaseUrl(baseUrl);
    if (normalized == null) {
      throw ApiException('Enter a valid backend URL.');
    }

    final reachable = await _canReach(normalized);
    if (!reachable) {
      throw ApiException('Could not reach $normalized. Check the backend and your connection, then try again.');
    }

    await setBaseUrl(normalized);
    return _baseUrl;
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshCookie = null;
    await _storage.writeTokens(accessToken: null, refreshCookie: null);
  }

  Future<void> setSession({
    required String? accessToken,
    required String? refreshCookie,
  }) async {
    _accessToken = accessToken;
    _refreshCookie = refreshCookie;
    await _storage.writeTokens(
      accessToken: accessToken,
      refreshCookie: refreshCookie,
    );
  }

  Future<dynamic> get(
    String path, {
    bool auth = false,
    Map<String, String?>? query,
  }) {
    return _request(
      method: 'GET',
      path: path,
      auth: auth,
      query: query,
    );
  }

  Future<dynamic> post(
    String path, {
    bool auth = false,
    Object? body,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'POST',
      path: path,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> put(
    String path, {
    bool auth = false,
    Object? body,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'PUT',
      path: path,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> patch(
    String path, {
    bool auth = false,
    Object? body,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'PATCH',
      path: path,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> delete(
    String path, {
    bool auth = false,
    Object? body,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'DELETE',
      path: path,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> postMultipart(
    String path, {
    bool auth = false,
    required List<String> filePaths,
    String fieldName = 'images',
    Map<String, String>? fields,
    bool retryOnNetworkFailure = true,
  }) async {
    final uri = _buildUri(path, null);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll({
      'Accept': 'application/json',
      if (auth && _accessToken != null) 'Authorization': 'Bearer $_accessToken',
      if (_refreshCookie != null) 'Cookie': _refreshCookie!,
    });
    if (fields != null) {
      request.fields.addAll(fields);
    }
    for (final filePath in filePaths) {
      request.files.add(await http.MultipartFile.fromPath(fieldName, filePath));
    }

    http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await request.send();
    } on TimeoutException {
      if (retryOnNetworkFailure &&
          await _switchToReachableAlternateBaseUrl()) {
        return postMultipart(
          path,
          auth: auth,
          filePaths: filePaths,
          fieldName: fieldName,
          fields: fields,
          retryOnNetworkFailure: false,
        );
      }
      throw ApiException('Upload timed out. Please try again.');
    } on SocketException catch (error) {
      if (retryOnNetworkFailure &&
          await _switchToReachableAlternateBaseUrl()) {
        return postMultipart(
          path,
          auth: auth,
          filePaths: filePaths,
          fieldName: fieldName,
          fields: fields,
          retryOnNetworkFailure: false,
        );
      }
      throw ApiException('Upload failed: $error');
    } catch (error) {
      throw ApiException('Upload failed: $error');
    }

    final response = await http.Response.fromStream(streamedResponse);
    final decoded = _decodeBody(response);
    if (response.statusCode >= 400 || decoded['success'] == false) {
      final message = (decoded['message'] ?? decoded['error'] ?? 'Upload failed').toString();
      if (response.statusCode == 401) {
        throw AuthenticationRequiredException(message);
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
    return decoded['data'];
  }

  Future<dynamic> _request({
    required String method,
    required String path,
    required bool auth,
    Object? body,
    Map<String, String?>? query,
    Map<String, String>? headers,
    bool retryOnAuthFailure = true,
    bool retryOnNetworkFailure = true,
  }) async {
    final uri = _buildUri(path, query);
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && _accessToken != null) 'Authorization': 'Bearer $_accessToken',
      if (_refreshCookie != null) 'Cookie': _refreshCookie!,
      ...?headers,
    };

    http.Response response;

    try {
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: requestHeaders);
          break;
        case 'POST':
          response = await _client.post(
            uri,
            headers: requestHeaders,
            body: body == null ? null : jsonEncode(body),
          );
          break;
        case 'PUT':
          response = await _client.put(
            uri,
            headers: requestHeaders,
            body: body == null ? null : jsonEncode(body),
          );
          break;
        case 'PATCH':
          response = await _client.patch(
            uri,
            headers: requestHeaders,
            body: body == null ? null : jsonEncode(body),
          );
          break;
        case 'DELETE':
          response = await _client.delete(
            uri,
            headers: requestHeaders,
            body: body == null ? null : jsonEncode(body),
          );
          break;
        default:
          throw ApiException('Unsupported method: $method');
      }
    } on TimeoutException {
      if (retryOnNetworkFailure &&
          await _switchToReachableAlternateBaseUrl()) {
        return _request(
          method: method,
          path: path,
          auth: auth,
          body: body,
          query: query,
          headers: headers,
          retryOnAuthFailure: retryOnAuthFailure,
          retryOnNetworkFailure: false,
        );
      }
      throw ApiException('Request timed out. Please try again.');
    } on SocketException catch (error) {
      if (retryOnNetworkFailure &&
          await _switchToReachableAlternateBaseUrl()) {
        return _request(
          method: method,
          path: path,
          auth: auth,
          body: body,
          query: query,
          headers: headers,
          retryOnAuthFailure: retryOnAuthFailure,
          retryOnNetworkFailure: false,
        );
      }
      throw ApiException('Network error: $error');
    } catch (error) {
      throw ApiException('Network error: $error');
    }

    if (response.statusCode == 401 && auth && retryOnAuthFailure) {
      final refreshed = await _refreshAccessToken();
      if (refreshed) {
        return _request(
          method: method,
          path: path,
          auth: auth,
          body: body,
          query: query,
          headers: headers,
          retryOnAuthFailure: false,
          retryOnNetworkFailure: false,
        );
      }

      throw AuthenticationRequiredException('Your session expired. Please sign in again.');
    }

    final decoded = _decodeBody(response);
    final maybeCookie = _extractRefreshCookie(response.headers['set-cookie']);
    final responseData = decoded['data'];

    if (response.statusCode >= 400 || decoded['success'] == false) {
      final message = (decoded['message'] ?? decoded['error'] ?? 'Request failed').toString();
      if (response.statusCode == 401) {
        throw AuthenticationRequiredException(message);
      }
      throw ApiException(message, statusCode: response.statusCode);
    }

    final maybeAccessToken = responseData is Map<String, dynamic>
        ? responseData['accessToken']?.toString()
        : null;

    if (maybeAccessToken != null || maybeCookie != null) {
      await setSession(
        accessToken: maybeAccessToken ?? _accessToken,
        refreshCookie: maybeCookie ?? _refreshCookie,
      );
    }

    return responseData;
  }

  Future<bool> _refreshAccessToken() async {
    if (_refreshCookie == null || _refreshCookie!.isEmpty) {
      await clearSession();
      return false;
    }

    try {
      final response = await _client.post(
        _buildUri('/auth/refresh-token', null),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Cookie': _refreshCookie!,
        },
      );

      final decoded = _decodeBody(response);
      if (response.statusCode >= 400 || decoded['success'] == false) {
        await clearSession();
        return false;
      }

      final responseData = decoded['data'];
      final token = responseData is Map<String, dynamic>
          ? responseData['accessToken']?.toString()
          : null;
      final maybeCookie = _extractRefreshCookie(response.headers['set-cookie']);

      if (token == null || token.isEmpty) {
        await clearSession();
        return false;
      }

      await setSession(
        accessToken: token,
        refreshCookie: maybeCookie ?? _refreshCookie,
      );
      return true;
    } catch (_) {
      await clearSession();
      return false;
    }
  }

  JsonMap _decodeBody(http.Response response) {
    if (response.body.isEmpty) {
      return <String, dynamic>{'success': response.statusCode < 400, 'data': null};
    }

    try {
      return jsonDecode(response.body) as JsonMap;
    } catch (_) {
      if (response.statusCode >= 400) {
        throw ApiException(response.body, statusCode: response.statusCode);
      }
      return <String, dynamic>{'success': true, 'data': response.body};
    }
  }

  Uri _buildUri(String path, Map<String, String?>? query) {
    final base = Uri.parse(_baseUrl);
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    final cleanQuery = <String, String>{
      for (final entry in query?.entries ?? const Iterable<MapEntry<String, String?>>.empty())
        if (entry.value != null && entry.value!.isNotEmpty) entry.key: entry.value!,
    };

    return base.replace(
      path: '${base.path}/$normalizedPath'.replaceAll('//', '/'),
      queryParameters: cleanQuery.isEmpty ? null : cleanQuery,
    );
  }

  String? _extractRefreshCookie(String? rawCookieHeader) {
    if (rawCookieHeader == null || rawCookieHeader.isEmpty) return null;
    final match = RegExp(r'refreshToken=[^;]+').firstMatch(rawCookieHeader);
    return match?.group(0);
  }

  Future<String?> _findReachableBaseUrl({String? preferredBaseUrl}) async {
    final candidates = AppConfig.candidateApiBaseUrls(
      savedApiBaseUrl: preferredBaseUrl ?? _baseUrl,
    );
    final tried = <String>{};

    for (final candidate in candidates) {
      tried.add(candidate);
      if (await _canReach(candidate)) {
        return candidate;
      }
    }

    final lanCandidates = await _candidateLanBaseUrls(
      exclude: tried,
    );
    if (lanCandidates.isNotEmpty) {
      final reachable = await _findFirstReachableCandidate(
        lanCandidates,
      );
      if (reachable != null) {
        return reachable;
      }
    }

    return null;
  }

  Future<bool> _canReach(
    String baseUrl, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    try {
      final response = await _client
          .get(AppConfig.apiUri('/health', baseUrl: baseUrl))
          .timeout(timeout);
      if (response.statusCode != 200) {
        return false;
      }

      final decoded = _decodeBody(response);
      return decoded['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _switchToReachableAlternateBaseUrl() async {
    final reachable = await _findReachableBaseUrl();
    if (reachable == null || reachable == _baseUrl) {
      return false;
    }

    await setBaseUrl(reachable);
    return true;
  }

  Future<List<String>> _candidateLanBaseUrls({
    Set<String> exclude = const <String>{},
  }) async {
    final ordered = <String>{};

    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );

      for (final networkInterface in interfaces) {
        for (final address in networkInterface.addresses) {
          final host = address.address;
          if (!_isPrivateIpv4(host)) {
            continue;
          }

          for (final candidateHost in _candidateHostsForSubnet(host)) {
            final candidateBaseUrl = 'http://$candidateHost:5000/api';
            if (!exclude.contains(candidateBaseUrl)) {
              ordered.add(candidateBaseUrl);
            }
          }
        }
      }
    } catch (_) {
      return const <String>[];
    }

    return ordered.toList(growable: false);
  }

  bool _isPrivateIpv4(String value) {
    final octets = value.split('.');
    if (octets.length != 4) {
      return false;
    }

    final first = int.tryParse(octets[0]);
    final second = int.tryParse(octets[1]);
    if (first == null || second == null) {
      return false;
    }

    if (first == 10) {
      return true;
    }

    if (first == 172 && second >= 16 && second <= 31) {
      return true;
    }

    return first == 192 && second == 168;
  }

  List<String> _candidateHostsForSubnet(String localIpv4) {
    final octets = localIpv4.split('.');
    if (octets.length != 4) {
      return const <String>[];
    }

    final lastOctet = int.tryParse(octets[3]);
    if (lastOctet == null) {
      return const <String>[];
    }

    final prefix = '${octets[0]}.${octets[1]}.${octets[2]}.';
    final orderedHosts = <int>{};

    void add(int host) {
      if (host <= 0 || host >= 255 || host == lastOctet) {
        return;
      }
      orderedHosts.add(host);
    }

    for (final commonHost in <int>[
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      20,
      30,
      40,
      50,
      60,
      70,
      80,
      90,
      100,
      110,
      120,
      130,
      150,
      200,
      254,
    ]) {
      add(commonHost);
    }

    for (var offset = 1; offset <= 12; offset += 1) {
      add(lastOctet - offset);
      add(lastOctet + offset);
    }

    for (var host = 1; host <= 254; host += 1) {
      add(host);
    }

    return orderedHosts.map((host) => '$prefix$host').toList(growable: false);
  }

  Future<String?> _findFirstReachableCandidate(List<String> candidates) async {
    const batchSize = 32;
    const lanTimeout = Duration(milliseconds: 900);

    for (var index = 0; index < candidates.length; index += batchSize) {
      final batch = candidates
          .skip(index)
          .take(batchSize)
          .toList(growable: false);
      final reachable = await _findFirstReachableInBatch(
        batch,
        timeout: lanTimeout,
      );
      if (reachable != null) {
        return reachable;
      }
    }

    return null;
  }

  Future<String?> _findFirstReachableInBatch(
    List<String> candidates, {
    required Duration timeout,
  }) {
    final completer = Completer<String?>();
    var remaining = candidates.length;

    if (remaining == 0) {
      completer.complete(null);
      return completer.future;
    }

    for (final candidate in candidates) {
      _canReach(candidate, timeout: timeout)
          .then((reachable) {
            if (completer.isCompleted) {
              return;
            }

            if (reachable) {
              completer.complete(candidate);
              return;
            }

            remaining -= 1;
            if (remaining == 0) {
              completer.complete(null);
            }
          })
          .catchError((_) {
            if (completer.isCompleted) {
              return;
            }

            remaining -= 1;
            if (remaining == 0) {
              completer.complete(null);
            }
          });
    }

    return completer.future;
  }
}

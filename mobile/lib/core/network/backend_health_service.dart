import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class BackendStatus {
  const BackendStatus({
    required this.isReachable,
    required this.label,
    required this.details,
    required this.checkedAt,
  });

  final bool isReachable;
  final String label;
  final String details;
  final DateTime checkedAt;
}

class BackendHealthService {
  const BackendHealthService({this.baseUrl});

  final String? baseUrl;

  Future<BackendStatus> check() async {
    final resolvedBaseUrl = AppConfig.normalizeApiBaseUrl(baseUrl) ?? AppConfig.defaultApiBaseUrl;
    try {
      final response = await http
          .get(AppConfig.apiUri('/health', baseUrl: resolvedBaseUrl))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) {
        return BackendStatus(
          isReachable: false,
          label: 'Backend responded with ${response.statusCode}',
          details: 'Check that the CampusConnect backend is running on port 5000.',
          checkedAt: DateTime.now(),
        );
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final isOk = body['ok'] == true;

      return BackendStatus(
        isReachable: isOk,
        label: isOk ? 'Backend connected' : 'Unexpected health payload',
        details: 'Base URL: $resolvedBaseUrl',
        checkedAt: DateTime.now(),
      );
    } catch (error) {
      return BackendStatus(
        isReachable: false,
        label: 'Backend offline',
        details: 'Could not reach $resolvedBaseUrl. $error',
        checkedAt: DateTime.now(),
      );
    }
  }
}

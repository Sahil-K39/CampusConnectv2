import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'CampusConnect Mobile';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
  static const String usbDebugApiBaseUrl = 'http://127.0.0.1:5000/api';
  static const String emulatorApiBaseUrl = 'http://10.0.2.2:5000/api';
  static const String desktopApiBaseUrl = 'http://localhost:5000/api';
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '',
  );
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static String get defaultApiBaseUrl {
    final configured = normalizeApiBaseUrl(apiBaseUrl);
    if (configured != null) {
      return configured;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => usbDebugApiBaseUrl,
      _ => desktopApiBaseUrl,
    };
  }

  static List<String> candidateApiBaseUrls({String? savedApiBaseUrl}) {
    final ordered = <String>{};

    void add(String? value) {
      final normalized = normalizeApiBaseUrl(value);
      if (normalized != null) {
        ordered.add(normalized);
      }
    }

    add(savedApiBaseUrl);
    add(apiBaseUrl);

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        add(usbDebugApiBaseUrl);
        add(emulatorApiBaseUrl);
        add(desktopApiBaseUrl);
        break;
      default:
        add(desktopApiBaseUrl);
        add(usbDebugApiBaseUrl);
        break;
    }

    return ordered.toList(growable: false);
  }

  static String? normalizeApiBaseUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    final withoutTrailingSlash = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;

    return withoutTrailingSlash.endsWith('/api')
        ? withoutTrailingSlash
        : '$withoutTrailingSlash/api';
  }

  static Uri apiUri(String path, {String? baseUrl}) {
    final base = Uri.parse(normalizeApiBaseUrl(baseUrl) ?? defaultApiBaseUrl);
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return base.replace(
      path: '${base.path}/$normalizedPath'.replaceAll('//', '/'),
    );
  }

  static const String emulatorHint =
      'Android emulator uses 10.0.2.2 to reach your local backend.';
  static const String usbDebugHint =
      'Physical Android phones work best with 127.0.0.1 when adb reverse maps port 5000 over USB.';
  static const String wifiHint =
      'Auto-detect now scans your local Wi-Fi too. You can still enter your PC\'s IP manually, like http://192.168.x.x:5000/api, while the backend stays running on the same network.';
}

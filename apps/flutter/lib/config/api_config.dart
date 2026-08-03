import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const _overrideUrl = String.fromEnvironment('MYNDO_API_URL');

  static String get baseUrl {
    if (_overrideUrl.isNotEmpty) return _overrideUrl;

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'http://10.0.2.2:8787',
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux ||
      TargetPlatform.iOS =>
        'http://127.0.0.1:8787',
      TargetPlatform.fuchsia => 'http://127.0.0.1:8787',
    };
  }
}

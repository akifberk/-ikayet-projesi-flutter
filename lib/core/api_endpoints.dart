import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiEndpoints {
  static String get baseOrigin => 'http://127.0.0.1:8000';

  static String get baseUrl {
    if (kIsWeb) return '$baseOrigin/api';
    if (Platform.isAndroid)
      return 'http://10.0.2.2:8000/api'; // Android emulator
    return '$baseOrigin/api'; // desktop / iOS sim
  }

  static String complaints([int? id]) =>
      id == null ? '$baseUrl/complaints/' : '$baseUrl/complaints/$id/';

  static String get categories => '$baseUrl/categories/';
  static String get statuses => '$baseUrl/statuses/';

  static String resolveMediaUrl(String rawUrl) {
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    return '$baseOrigin$rawUrl';
  }
}

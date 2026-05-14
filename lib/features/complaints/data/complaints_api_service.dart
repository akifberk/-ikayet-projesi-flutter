import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../core/api_endpoints.dart';
import 'complaint_model.dart';

class ComplaintsApiService {
  Future<List<ComplaintModel>> fetchComplaints({
    String? category,
    String? status,
  }) async {
    final queryParameters = <String, String?>{
      'category': category,
      'status': status,
    }..removeWhere((_, value) => value == null);

    final uri = Uri.parse(ApiEndpoints.complaints()).replace(
      queryParameters: queryParameters.cast<String, String>(),
    );

    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch complaints: ${res.body}');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final results = body['results'] as List<dynamic>? ?? <dynamic>[];
    final list = results
        .map((e) => ComplaintModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return list;
  }

  Future<Map<String, String>> fetchCategories() async {
    final res = await http.get(Uri.parse(ApiEndpoints.categories));
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch categories: ${res.body}');
    }
    final decoded = jsonDecode(res.body);
    return _parseLookup(decoded);
  }

  Future<Map<String, String>> fetchStatuses() async {
    final res = await http.get(Uri.parse(ApiEndpoints.statuses));
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch statuses: ${res.body}');
    }
    final decoded = jsonDecode(res.body);
    return _parseLookup(decoded);
  }

  Future<ComplaintModel> getComplaint(int id) async {
    final res = await http.get(Uri.parse(ApiEndpoints.complaints(id)));
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch complaint: ${res.body}');
    }
    return ComplaintModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<ComplaintModel> createComplaint({
    required File imageFile,
    required String description,
    required String category,
    required double latitude,
    required double longitude,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse(ApiEndpoints.complaints()),
    );

    req.fields['description'] = description;
    req.fields['category'] = category;
    req.fields['latitude'] = latitude.toString();
    req.fields['longitude'] = longitude.toString();
    req.files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode != 201) {
      throw Exception('Failed to create complaint: ${res.body}');
    }

    return ComplaintModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Map<String, String> _parseLookup(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      if (decoded['results'] is List<dynamic>) {
        final list = decoded['results'] as List<dynamic>;
        return _lookupFromList(list);
      }
      return decoded.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      );
    }
    if (decoded is List<dynamic>) {
      return _lookupFromList(decoded);
    }
    return {};
  }

  Map<String, String> _lookupFromList(List<dynamic> list) {
    final entries = <String, String>{};
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final key = (item['key'] ?? item['value'] ?? item['code'])?.toString();
        final label =
            (item['label'] ?? item['name'] ?? item['title'] ?? key)?.toString();
        if (key != null && key.isNotEmpty && label != null) {
          entries[key] = label;
        }
      }
    }
    return entries;
  }
}

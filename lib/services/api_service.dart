import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/monitoring_models.dart';

class ApiService {
  static const String _baseUrl =
      'https://virtual-care-card-dev-api.azurewebsites.net/api/AppObserver';

  String _authToken = '';

  void setAuthToken(String token) {
    _authToken = token;
  }

  /// Fetch current state - uses last 7 days to ensure we get the latest wave
  Future<List<ApplicationData>> fetchCurrentState() async {
    final now = DateTime.now();
    final dateFormat = DateFormat('MM/dd/yyyy');
    final start = dateFormat.format(now.subtract(const Duration(days: 7)));
    final end = dateFormat.format(now);

    final url = Uri.parse(
      '$_baseUrl/FeaturesWaves?startDate=${Uri.encodeComponent(start)}&endDate=${Uri.encodeComponent(end)}',
    );

    final response = await http.get(
      url,
      headers: {
        'Accept': '*/*',
        'Authorization': 'Bearer $_authToken',
        'Origin': 'https://virtual-care-card-dev.azurewebsites.net',
        'Referer': 'https://virtual-care-card-dev.azurewebsites.net/',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> jsonList = json.decode(response.body);
      return jsonList.map((e) => ApplicationData.fromJson(e)).toList();
    } else {
      throw Exception(
          'Failed to load data: ${response.statusCode} ${response.body}');
    }
  }
}

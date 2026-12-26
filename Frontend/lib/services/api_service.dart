import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;

class ApiService {
  static const String _androidMode = 'usb';
  static const String _pcLanIp = '192.168.1.100';

  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:5000/api';

    if (Platform.isAndroid) {
      switch (_androidMode) {
        case 'usb':
          return 'http://127.0.0.1:5000/api';
        case 'wifi':
          return 'http://$_pcLanIp:5000/api';
        case 'emulator':
        default:
          return 'http://10.0.2.2:5000/api';
      }
    }

    if (Platform.isIOS) {
      return 'http://$_pcLanIp:5000/api';
    }

    return 'http://localhost:5000/api';
  }

  static Future<Map<String, dynamic>> optimizeRoute({
    required List<String> selectedStops,
    required String travelMode,
    List<Map<String, dynamic>> selectedPlaces = const [],
    String? initialDestination,
    double? originLat,
    double? originLng,
    double minRating = 0,
    bool openNowOnly = true,
  }) async {
    try {
      final body = <String, dynamic>{
        'selectedStops': selectedStops,
        'selectedPlaces': selectedPlaces,
        'travelMode': travelMode,
        'initialDestination': initialDestination ?? '',
        'minRating': minRating,
        'openNowOnly': openNowOnly,
      };

      if (originLat != null && originLng != null) {
        body['origin'] = {'lat': originLat, 'lng': originLng};
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/routes/optimize'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 90));

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 201 && data['success'] == true) {
        final payload = (data['data'] as Map<String, dynamic>?) ?? {};
        return {
          'success': true,
          'message': data['message'] ?? 'Routes calculated',
          'savedRouteId': payload['savedRouteId'],
          'routes': (payload['availableRoutes'] as List?) ?? [],
          'warnings': (payload['warnings'] as List?) ?? [],
          'unresolvedStops': (payload['unresolvedStops'] as List?) ?? [],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to optimize route',
        };
      }
    } catch (e) {
      debugPrint('API Error (optimizeRoute): $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Route for the rest of a journey; [stops] stay in the order given.
  /// Returns null if the server could not provide one.
  static Future<Map<String, dynamic>?> reroute({
    required Map<String, double> origin,
    double? heading,
    required String travelMode,
    required String objective,
    required List<Map<String, double>> stops,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/routes/reroute'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'origin': origin,
            if (heading != null) 'heading': heading,
            'travelMode': travelMode,
            'objective': objective,
            'stops': stops,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['data'] as Map<String, dynamic>?;
  }

  static Future<Map<String, dynamic>> getNearbyPlaces({
    required double lat,
    required double lng,
    double radius = 3000,
    String? subcategory,
    double minRating = 0,
  }) async {
    try {
      final query = Uri.parse('$baseUrl/routes/nearby').replace(
        queryParameters: {
          'lat': '$lat',
          'lng': '$lng',
          'radius': '$radius',
          'minRating': '$minRating',
          if (subcategory != null) 'subcategory': subcategory,
        },
      );

      final response =
          await http.get(query).timeout(const Duration(seconds: 30));
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      return data['success'] == true
          ? {
              'success': true,
              'count': data['count'] ?? 0,
              'places': (data['data'] as List?) ?? [],
            }
          : {
              'success': false,
              'message': data['message'] ?? 'Failed to fetch places',
            };
    } catch (e) {
      debugPrint('API Error (getNearbyPlaces): $e');
      return {'success': false, 'message': '$e'};
    }
  }
}
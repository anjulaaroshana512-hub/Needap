import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_polyline_algorithm/google_polyline_algorithm.dart';
import 'package:geolocator/geolocator.dart';
import '../navigation/navigation_session.dart';
import '../navigation/route_tracker.dart';
import '../services/api_service.dart';

const Color _kUserArrowBlue = Color(0xFF29B6F6);

// ✅ Dark Map Style (navy/teal theme)
const String _darkMapStyle = r'''
[
  {
    "elementType": "geometry",
    "stylers": [
      { "color": "#0B1E2D" }
    ]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#8FA8BF" }
    ]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [
      { "color": "#0B1E2D" }
    ]
  },
  {
    "featureType": "administrative",
    "elementType": "geometry",
    "stylers": [
      { "color": "#1E3A4F" }
    ]
  },
  {
    "featureType": "administrative.country",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#9E9E9E" }
    ]
  },
  {
    "featureType": "administrative.land_parcel",
    "stylers": [
      { "visibility": "off" }
    ]
  },
  {
    "featureType": "administrative.locality",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#B0C4DE" }
    ]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#7A8FA3" }
    ]
  },
  {
    "featureType": "poi.park",
    "elementType": "geometry",
    "stylers": [
      { "color": "#102F3A" }
    ]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#6B8E9B" }
    ]
  },
  {
    "featureType": "road",
    "elementType": "geometry.fill",
    "stylers": [
      { "color": "#1B3A4B" }
    ]
  },
  {
    "featureType": "road",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#8FA8BF" }
    ]
  },
  {
    "featureType": "road.arterial",
    "elementType": "geometry",
    "stylers": [
      { "color": "#254B5E" }
    ]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry",
    "stylers": [
      { "color": "#2E6076" }
    ]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry.stroke",
    "stylers": [
      { "color": "#1A3D4D" }
    ]
  },
  {
    "featureType": "road.highway.controlled_access",
    "elementType": "geometry",
    "stylers": [
      { "color": "#3A7A93" }
    ]
  },
  {
    "featureType": "road.local",
    "elementType": "geometry",
    "stylers": [
      { "color": "#163140" }
    ]
  },
  {
    "featureType": "transit",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#6B8E9B" }
    ]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [
      { "color": "#072233" }
    ]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#4A7A96" }
    ]
  }
]
''';

class MapScreen extends StatefulWidget {
  final Map<String, dynamic>? route;
  final List<Map<String, dynamic>>? allRoutes;
  final LatLng? initialCenter;

  const MapScreen({
    super.key,
    this.route,
    this.allRoutes,
    this.initialCenter,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  StreamSubscription<Position>? _positionSub;

  LatLng _currentLocation = const LatLng(6.9271, 79.8612);
  double _currentHeading = 0.0;
  bool _locationReady = false;
  Map<String, dynamic>? _selectedRoute;

  Offset? _userScreenOffset;
  bool _updatingScreenPos = false;

  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};

  NavigationSession? _session;
  Timer? _gpsTimer;
  DateTime? _lastFixAt;
  bool _gpsWeak = false;
  bool _follow = true;
  bool _starting = false;
  double _cameraBearing = 0;

  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color orangeAccent = Color(0xFFF59E0B);
  static const Color redPin = Color(0xFFEA4335);
  static const Color bluePin = Color(0xFF1A73E8);
  static const LatLng _colomboDefault = LatLng(6.9271, 79.8612);

  @override
  void initState() {
    super.initState();

    _selectedRoute = widget.route ??
        (widget.allRoutes != null && widget.allRoutes!.isNotEmpty
            ? widget.allRoutes!.first
            : null);

    if (widget.initialCenter != null) {
      _currentLocation = widget.initialCenter!;
      _locationReady = true;
    } else {
      _initLocation();
    }
  }

  @override
  void dispose() {
    _session?.close();
    _gpsTimer?.cancel();
    _positionSub?.cancel();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      LatLng loc = LatLng(pos.latitude, pos.longitude);
      if (pos.accuracy > 3000) {
        loc = _colomboDefault;
      }

      if (!mounted || _starting || _session != null) return;
      setState(() {
        _currentLocation = loc;
        _currentHeading =
            (pos.heading >= 0 && pos.heading <= 360) ? pos.heading : 0.0;
        _locationReady = true;
      });

      await _rebuildRouteVisuals();
      await _updateUserScreenPosition();

      if (!mounted || _starting || _session != null) return;
      await _positionSub?.cancel();
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen((p) {
        if (p.accuracy > 3000) return;
        if (!mounted) return;
        setState(() {
          _currentLocation = LatLng(p.latitude, p.longitude);
          if (p.heading >= 0 && p.heading <= 360) {
            _currentHeading = p.heading;
          }
        });
        _updateUserScreenPosition();
        // Route markers don't depend on the user's position. Rebuilding here
        // redrew every icon and reset the user's zoom every few metres.
        if (_selectedRoute == null) _rebuildRouteVisuals();
      });
    } catch (e) {
      debugPrint('Location error: $e');
      if (mounted) {
        setState(() {
          _currentLocation = _colomboDefault;
          _locationReady = true;
        });
        await _rebuildRouteVisuals();
        await _updateUserScreenPosition();
      }
    }
  }

  Future<void> _updateUserScreenPosition() async {
    final controller = _mapController;
    if (controller == null || !mounted || _updatingScreenPos) return;
    _updatingScreenPos = true;
    try {
      final coord = await controller.getScreenCoordinate(_currentLocation);
      if (!mounted) return;
      // Android reports physical pixels; iOS and web report logical pixels.
      final ratio = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? MediaQuery.devicePixelRatioOf(context)
          : 1.0;
      final newOffset = Offset(coord.x / ratio, coord.y / ratio);
      if (_userScreenOffset == null ||
          (_userScreenOffset! - newOffset).distance > 0.5) {
        setState(() => _userScreenOffset = newOffset);
      }
    } catch (e) {
      debugPrint('getScreenCoordinate error: $e');
    } finally {
      _updatingScreenPos = false;
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    if (encoded.isEmpty) return [];
    try {
      final coords = decodePolyline(encoded);
      if (coords == null) return [];
      return coords
          .map((c) => LatLng(c[0].toDouble(), c[1].toDouble()))
          .toList();
    } catch (e) {
      debugPrint('Polyline decode error: $e');
      return [];
    }
  }

  double _toRad(double deg) => deg * math.pi / 180.0;

  double _haversineMeters(LatLng a, LatLng b) {
    const double earthRadius = 6371008.8;
    final dLat = _toRad(b.latitude - a.latitude);
    final dLng = _toRad(b.longitude - a.longitude);
    final lat1 = _toRad(a.latitude);
    final lat2 = _toRad(b.latitude);
    final h = (1 - math.cos(dLat)) / 2 +
        math.cos(lat1) * math.cos(lat2) * ((1 - math.cos(dLng)) / 2);
    return 2 * earthRadius * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
  }

  IconData _categoryIcon(String category, bool isDestination) {
    if (isDestination) return Icons.flag;
    final c = category.toLowerCase();
    if (c.contains('atm')) return Icons.atm;
    if (c.contains('bank')) return Icons.account_balance;
    if (c.contains('fuel') || c.contains('petrol') || c.contains('diesel')) {
      return Icons.local_gas_station;
    }
    if (c.contains('ev') || c.contains('charging')) {
      return Icons.ev_station;
    }
    if (c.contains('pharmacy') || c.contains('medical')) {
      return Icons.local_pharmacy;
    }
    if (c.contains('hospital')) return Icons.local_hospital;
    if (c.contains('supermarket') ||
        c.contains('mart') ||
        c.contains('grocery')) {
      return Icons.shopping_cart;
    }
    if (c.contains('restaurant') || c.contains('food')) {
      return Icons.restaurant;
    }
    if (c.contains('cafe') || c.contains('bakery')) {
      return Icons.local_cafe;
    }
    if (c.contains('post')) return Icons.local_post_office;
    if (c.contains('hotel') || c.contains('resort')) return Icons.hotel;
    if (c.contains('book')) return Icons.menu_book;
    return Icons.place;
  }

  // Marker size on screen, relative to the drawing coordinates used below.
  // At 0.8 the waypoint pin is about 27 x 44 logical pixels, close to the
  // default Google Maps pin.
  static const double _markerScale = 0.8;

  // Renders a drawing at the device's pixel density (sharp), and tells the map
  // its logical size (same on-screen size on Android, iOS and web).
  Future<BitmapDescriptor> _toMarkerIcon(
    ui.PictureRecorder recorder,
    double width,
    double height,
    double pixelRatio,
  ) async {
    final drawing = recorder.endRecording();
    final scaled = ui.PictureRecorder();
    Canvas(scaled)
      ..scale(_markerScale * pixelRatio)
      ..drawPicture(drawing);
    final img = await scaled.endRecording().toImage(
          (width * _markerScale * pixelRatio).round(),
          (height * _markerScale * pixelRatio).round(),
        );
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      data!.buffer.asUint8List(),
      width: width * _markerScale,
      height: height * _markerScale,
    );
  }

  double get _pixelRatio => WidgetsBinding
      .instance.platformDispatcher.views.first.devicePixelRatio;

  Future<BitmapDescriptor> _createOriginPinBitmap() async {
    const double width = 40;
    const double height = 52;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final pinPath = Path()
      ..moveTo(width / 2, height)
      ..cubicTo(width * 0.15, height * 0.72, 4, height * 0.55, 4, height * 0.38)
      ..arcToPoint(
        Offset(width - 4, height * 0.38),
        radius: Radius.circular(width / 2 - 4),
        largeArc: true,
      )
      ..cubicTo(width - 4, height * 0.55, width * 0.85, height * 0.72,
          width / 2, height)
      ..close();

    canvas.drawPath(pinPath, Paint()..color = accentTeal);
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.drawCircle(
      Offset(width / 2, height * 0.38),
      9,
      Paint()..color = Colors.white,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.trip_origin.codePoint),
        style: TextStyle(
          fontSize: 12,
          fontFamily: Icons.trip_origin.fontFamily,
          package: Icons.trip_origin.fontPackage,
          color: accentTeal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset((width - tp.width) / 2, height * 0.38 - tp.height / 2),
    );

    return _toMarkerIcon(recorder, width, height, _pixelRatio);
  }

  Future<BitmapDescriptor> _createPlaceMarkerBitmap({
    required String name,
    required String category,
    required int order,
    required bool isFirst,
    required bool isDestination,
    String? rating,
  }) async {
    const double width = 168;
    const double height = 72;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final pinColor = isDestination
        ? bluePin
        : (isFirst ? orangeAccent : redPin);

    const double pinTipX = 22;
    const double pinTipY = 66;

    final pinPath = Path()
      ..moveTo(pinTipX, pinTipY)
      ..cubicTo(
        pinTipX - 16,
        pinTipY - 14,
        pinTipX - 17,
        pinTipY - 28,
        pinTipX - 17,
        pinTipY - 38,
      )
      ..arcToPoint(
        Offset(pinTipX + 17, pinTipY - 38),
        radius: const Radius.circular(17),
        largeArc: true,
      )
      ..cubicTo(
        pinTipX + 17,
        pinTipY - 28,
        pinTipX + 16,
        pinTipY - 14,
        pinTipX,
        pinTipY,
      )
      ..close();

    canvas.drawPath(
      pinPath.shift(const Offset(0, 1.5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    canvas.drawPath(pinPath, Paint()..color = pinColor);
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final innerCenter = Offset(pinTipX, pinTipY - 38);
    canvas.drawCircle(
        innerCenter, 10.5, Paint()..color = const Color(0xFF0B1E2D));

    final catIcon = _categoryIcon(category, isDestination);
    final iconTp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(catIcon.codePoint),
        style: TextStyle(
          fontSize: 11,
          fontFamily: catIcon.fontFamily,
          package: catIcon.fontPackage,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    iconTp.paint(
      canvas,
      Offset(innerCenter.dx - iconTp.width / 2,
          innerCenter.dy - iconTp.height / 2),
    );

    final badgeLeft = 44.0;
    final badgeRight = width - 4;
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(badgeLeft, 8, badgeRight, 58),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      badgeRect.shift(const Offset(0, 1.5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawRRect(
      badgeRect,
      Paint()..color = const Color(0xFF0B1E2D),
    );
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..color = pinColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final orderLabel = isDestination
        ? 'Destination'
        : (isFirst ? '1st Stop' : 'Stop $order');
    final catLabel = isDestination
        ? (name == 'Destination' ? '' : ' • $name')
        : (category.isNotEmpty ? ' • ${_shortCategory(category)}' : '');
    final topTp = TextPainter(
      text: TextSpan(
        text: '$orderLabel$catLabel',
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: isFirst ? orangeAccent : Colors.white70,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: badgeRight - badgeLeft - 12);
    topTp.paint(canvas, Offset(badgeLeft + 6, 12));

    final nameTp = TextPainter(
      text: TextSpan(
        text: name,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: badgeRight - badgeLeft - 12);
    nameTp.paint(canvas, Offset(badgeLeft + 6, 25));

    final subText = rating != null ? '★ $rating' : '';
    if (subText.isNotEmpty) {
      final rateTp = TextPainter(
        text: TextSpan(
          text: subText,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFFD54F),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      rateTp.paint(canvas, Offset(badgeLeft + 6, 40));
    }

    return _toMarkerIcon(recorder, width, height, _pixelRatio);
  }

  String _shortCategory(String cat) {
    if (cat.length <= 16) return cat;
    return '${cat.substring(0, 14)}…';
  }

  /// The one visible route, plus dashed links to stops set back from the road.
  List<Polyline> _routePolylines(
    List<LatLng> points,
    List waypoints, {
    int from = 0,
  }) {
    if (points.isEmpty) return [];
    final lines = <Polyline>[
      Polyline(
        polylineId: const PolylineId('main_route_outline'),
        points: points,
        width: 8,
        color: Colors.black.withValues(alpha: 0.5),
      ),
      Polyline(
        polylineId: const PolylineId('main_route'),
        points: points,
        width: 5,
        color: const Color(0xFF00E5FF),
      ),
    ];
    for (int idx = from; idx < waypoints.length; idx++) {
      final wp = _waypointLatLng(waypoints[idx]);
      LatLng nearest = points.first;
      double best = double.infinity;
      for (final p in points) {
        final d = _haversineMeters(p, wp);
        if (d < best) {
          best = d;
          nearest = p;
        }
      }
      if (best > 6) {
        lines.add(
          Polyline(
            polylineId: PolylineId('connector_$idx'),
            points: [nearest, wp],
            width: 3,
            color: const Color(0xFF00E5FF),
            patterns: [PatternItem.dash(4), PatternItem.gap(4)],
          ),
        );
      }
    }
    return lines;
  }

  LatLng _waypointLatLng(dynamic waypoint) => LatLng(
        (waypoint['lat'] as num).toDouble(),
        (waypoint['lng'] as num).toDouble(),
      );

  // ---------------- Live navigation ----------------

  Future<void> _startNavigation() async {
    final route = _selectedRoute;
    if (route == null || _starting || _session != null) return;
    final waypoints = (route['waypoints'] as List?) ?? [];
    final path = _decodePolyline((route['geometry'] as String?) ?? '');
    if (waypoints.isEmpty || path.length < 2) return;

    _starting = true;
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (!await Geolocator.isLocationServiceEnabled() ||
          perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Turn on location access to start navigation.')));
        }
        return;
      }
      await _positionSub?.cancel();
      if (!mounted) return;

      final stops = [
        for (final w in waypoints)
          GeoPoint(_waypointLatLng(w).latitude, _waypointLatLng(w).longitude),
      ];
      late final NavigationSession session;
      session = NavigationSession(
        initial: RoutePlan(
          [for (final p in path) GeoPoint(p.latitude, p.longitude)],
          _parseLegs(route['legs']),
          (route['durationSeconds'] as num?)?.toDouble() ?? 0,
        ),
        allStops: stops,
        fetch: (origin, heading, remaining) async {
          final data = await ApiService.reroute(
            origin: {'lat': origin.lat, 'lng': origin.lng},
            heading: heading,
            travelMode: (route['travelMode'] ?? 'Car').toString(),
            objective: route['routeId'] == 'distance' ? 'shortest' : 'fastest',
            stops: [
              for (final s in remaining) {'lat': s.lat, 'lng': s.lng},
            ],
          );
          if (data == null) return null;
          return RoutePlan(
            [
              for (final p in _decodePolyline(data['geometry'] as String))
                GeoPoint(p.latitude, p.longitude),
            ],
            _parseLegs(data['legs']),
            (data['durationSeconds'] as num).toDouble(),
          );
        },
        onRouteChanged: () {
          if (mounted && _session == session) _renderNavigation();
        },
      );

      setState(() {
        _session = session;
        _follow = true;
        _lastFixAt = DateTime.now();
      });
      _renderNavigation();

      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 0,
        ),
      ).listen(_onNavigationFix, onError: (e) {
        debugPrint('Location stream error: $e');
        if (mounted) setState(() => _gpsWeak = true);
      });

      _gpsTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        final weak = DateTime.now().difference(_lastFixAt!).inSeconds >= 15;
        if (mounted && weak != _gpsWeak) setState(() => _gpsWeak = weak);
      });
    } finally {
      _starting = false;
    }
  }

  List<RouteLeg> _parseLegs(dynamic legs) => [
        for (final l in (legs as List?) ?? [])
          RouteLeg(
            (l['distanceMeters'] as num).toDouble(),
            (l['durationSeconds'] as num).toDouble(),
          ),
      ];

  Future<void> _onNavigationFix(Position p) async {
    final session = _session;
    if (session == null || !mounted) return;
    final before = session.completedStops;
    final pending = session.onFix(
        GpsFix(GeoPoint(p.latitude, p.longitude), p.accuracy, p.timestamp));
    // onFix filters synchronously; a reroute, if any, continues in the background.
    final usable = session.filter.accepts(p.timestamp);
    if (usable) {
      _lastFixAt = DateTime.now();
      setState(() {
        _gpsWeak = false;
        // Raw position: it is never moved onto the road.
        _currentLocation = LatLng(p.latitude, p.longitude);
        _currentHeading = session.filter.heading ?? _currentHeading;
      });
      _renderNavigation(markersChanged: session.completedStops != before);
      if (_follow) {
        await _mapController?.animateCamera(
          CameraUpdate.newCameraPosition(CameraPosition(
            target: _currentLocation,
            zoom: 17,
            tilt: 45,
            bearing: _currentHeading,
          )),
        );
      }
      await _updateUserScreenPosition();
    }
    await pending;
    if (mounted && _session == session) setState(() {});
  }

  void _renderNavigation({bool markersChanged = false}) {
    final session = _session;
    if (session == null) return;
    final tracker = session.tracker;
    final matched = tracker.matched;
    // While on the route, hide the part already driven.
    final points = [
      if (matched != null) LatLng(matched.lat, matched.lng),
      for (final p
          in tracker.path.skip(matched != null ? tracker.segment + 1 : 0))
        LatLng(p.lat, p.lng),
    ];
    final waypoints = (_selectedRoute?['waypoints'] as List?) ?? [];
    setState(() {
      _polylines =
          _routePolylines(points, waypoints, from: session.completedStops)
              .toSet();
      if (markersChanged) {
        _markers = _markers.map((m) {
          final id = m.markerId.value;
          final done = id.startsWith('waypoint_') &&
              int.parse(id.substring(9)) < session.completedStops;
          return done ? m.copyWith(alphaParam: 0.45) : m;
        }).toSet();
      }
    });
  }

  Future<void> _stopNavigation() async {
    _session?.close();
    _gpsTimer?.cancel();
    await _positionSub?.cancel();
    if (!mounted) return;
    setState(() {
      _session = null;
      _gpsWeak = false;
    });
    await _rebuildRouteVisuals();
    await _initLocation();
  }

  Widget _navigationPanel() {
    final session = _session;
    String? status;
    if (session != null) {
      if (session.arrived) {
        status = 'You have arrived.';
      } else if (_gpsWeak) {
        status = 'Waiting for GPS signal…';
      } else if (session.rerouting) {
        status = 'Updating route…';
      } else if (session.failed) {
        status = 'Could not update the route. Retrying.';
      } else {
        final km = session.tracker.remainingMeters / 1000;
        final mins = (session.tracker.remainingSeconds / 60).ceil();
        status = '${km.toStringAsFixed(1)} km · $mins mins left · '
            'Stop ${session.completedStops + 1} of ${session.allStops.length}';
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(status,
                  style: const TextStyle(
                      color: textDark, fontWeight: FontWeight.w600)),
            ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentTeal,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            icon: Icon(session == null ? Icons.navigation : Icons.close),
            label: Text(session == null ? 'Start' : 'End navigation'),
            onPressed: session == null ? _startNavigation : _stopNavigation,
          ),
        ],
      ),
    );
  }

  Future<void> _rebuildRouteVisuals() async {
    final route = _selectedRoute;
    final newPolylines = <Polyline>[];
    final newMarkers = <Marker>[];
    final allPoints = <LatLng>[];

    if (route == null) {
      allPoints.add(_currentLocation);
      if (!mounted) return;
      setState(() {
        _polylines = {};
        _markers = {};
      });
      if (_mapController != null) {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(_currentLocation, 14),
        );
        await _updateUserScreenPosition();
      }
      return;
    }

    final waypoints = (route['waypoints'] as List?) ?? [];
    final polylinePoints =
        _decodePolyline((route['geometry'] as String?) ?? '');

    newPolylines.addAll(_routePolylines(polylinePoints, waypoints));

    if (polylinePoints.isNotEmpty) {
      allPoints.addAll(polylinePoints);

      newMarkers.add(
        Marker(
          markerId: const MarkerId('origin'),
          position: polylinePoints.first,
          icon: await _createOriginPinBitmap(),
          anchor: const Offset(0.5, 1.0),
          infoWindow: const InfoWindow(title: 'Starting Point'),
        ),
      );
    }

    for (int idx = 0; idx < waypoints.length; idx++) {
      final map = Map<String, dynamic>.from(waypoints[idx] as Map);
      final lat = (map['lat'] as num).toDouble();
      final lng = (map['lng'] as num).toDouble();
      final wpLatLng = LatLng(lat, lng);
      allPoints.add(wpLatLng);

      final name = (map['name'] ?? 'Stop').toString();
      final category = (map['category'] ?? map['needName'] ?? '').toString();
      final rating = map['rating'];
      final order = (map['order'] as int?) ?? (idx + 1);
      final isFirst = map['isFirstStop'] == true || order == 1;
      final isDestination = category.toLowerCase() == 'destination' ||
          name == 'Destination' ||
          name == 'Final Stop';

      final icon = await _createPlaceMarkerBitmap(
        name: name,
        category: category,
        order: order,
        isFirst: isFirst,
        isDestination: isDestination,
        rating: rating?.toString(),
      );

      final anchorX = 22.0 / 168.0;
      final anchorY = 66.0 / 72.0;

      newMarkers.add(
        Marker(
          markerId: MarkerId('waypoint_$idx'),
          position: wpLatLng,
          icon: icon,
          anchor: Offset(anchorX, anchorY),
          zIndex: isFirst ? 5 : 3,
          onTap: () => _showWaypointDetails(map),
        ),
      );
    }

    if (!mounted) return;
    setState(() {
      _polylines = newPolylines.toSet();
      _markers = newMarkers.toSet();
    });

    await _fitCameraToPoints(allPoints);
    await _updateUserScreenPosition();
  }

  Future<void> _fitCameraToPoints(List<LatLng> points) async {
    if (_mapController == null || points.isEmpty) return;

    if (points.length == 1) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 15),
      );
      return;
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    if ((maxLat - minLat).abs() < 1e-6 && (maxLng - minLng).abs() < 1e-6) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 15),
      );
      return;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    await _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 72.0),
    );
  }

  void _showWaypointDetails(Map<String, dynamic> waypoint) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final name = (waypoint['name'] ?? 'Stop').toString();
        final category =
            (waypoint['category'] ?? waypoint['needName'] ?? '').toString();
        final address = (waypoint['formattedAddress'] ?? '').toString();
        final rating = waypoint['rating'];
        final ratingCount = waypoint['userRatingCount'];
        final openNow = waypoint['openNow'];
        final order = waypoint['order'];
        final isFirst = waypoint['isFirstStop'] == true;

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (order != null)
                    _badge(
                      isFirst ? '1st Stop' : 'Stop $order',
                      isFirst ? orangeAccent : accentTeal,
                    ),
                  if (category.isNotEmpty)
                    _badge(
                      category,
                      category.toLowerCase() == 'destination'
                          ? bluePin
                          : accentTeal,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (address.isNotEmpty) ...[
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        address,
                        style: const TextStyle(fontSize: 12.5, color: textDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              if (rating != null) ...[
                Row(
                  children: [
                    const Icon(Icons.star, size: 16, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      '$rating ${ratingCount != null ? "($ratingCount reviews)" : ""}',
                      style: const TextStyle(fontSize: 12.5, color: textDark),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              if (openNow != null) ...[
                Row(
                  children: [
                    Icon(
                      openNow == true ? Icons.check_circle : Icons.cancel,
                      size: 16,
                      color: openNow == true ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      openNow == true ? 'Open now' : 'Closed',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: openNow == true ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  LatLng _initialTarget() {
    final route = _selectedRoute;
    if (route != null) {
      final pts = _decodePolyline((route['geometry'] as String?) ?? '');
      if (pts.isNotEmpty) return pts.first;
      final wps = (route['waypoints'] as List?) ?? [];
      if (wps.isNotEmpty) {
        final w = wps.first as Map;
        return LatLng(
          (w['lat'] as num).toDouble(),
          (w['lng'] as num).toDouble(),
        );
      }
    }
    return _currentLocation;
  }

  @override
  Widget build(BuildContext context) {
    final route = _selectedRoute;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Route Map',
          style: TextStyle(
              color: textDark, fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
        iconTheme: const IconThemeData(color: textDark),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: () async {
              if (_session != null) {
                _follow = true;
                await _mapController?.animateCamera(
                  CameraUpdate.newLatLngZoom(_currentLocation, 17),
                );
                return;
              }
              final pts =
                  _decodePolyline((route?['geometry'] as String?) ?? '');
              if (pts.isNotEmpty) {
                await _fitCameraToPoints(pts);
              } else {
                _mapController?.animateCamera(
                  CameraUpdate.newLatLngZoom(_currentLocation, 15),
                );
              }
              await _updateUserScreenPosition();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Touching the map pauses camera follow; the location button resumes.
          Listener(
            onPointerDown: (_) => _follow = false,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _initialTarget(),
                zoom: 14,
              ),
              style: _darkMapStyle,
              onMapCreated: (controller) async {
                _mapController = controller;
                await _rebuildRouteVisuals();
                await _updateUserScreenPosition();
              },
              onCameraMove: (position) {
                _cameraBearing = position.bearing;
                _updateUserScreenPosition();
              },
              onCameraIdle: () {
                _updateUserScreenPosition();
              },
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              mapToolbarEnabled: false,
            ),
          ),

          if (_userScreenOffset != null)
            Positioned(
              left: _userScreenOffset!.dx - 34,
              top: _userScreenOffset!.dy - 34,
              child: IgnorePointer(
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: CustomPaint(
                    painter: _UserArrowPainter(
                      headingDeg: _currentHeading - _cameraBearing,
                    ),
                  ),
                ),
              ),
            ),

          if (_session == null &&
              widget.allRoutes != null &&
              widget.allRoutes!.length > 1)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                children: widget.allRoutes!.map((r) {
                  final isSelected =
                      r['routeId'] == _selectedRoute?['routeId'];
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(
                          r['routeId'] == 'distance'
                              ? 'Shorter'
                              : 'Time-Optimized',
                          style: TextStyle(
                            fontSize: 12,
                            color: isSelected ? Colors.white : textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: accentTeal,
                        backgroundColor: Colors.white,
                        onSelected: (_) async {
                          setState(() {
                            _selectedRoute = Map<String, dynamic>.from(r);
                          });
                          await _rebuildRouteVisuals();
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          if (route != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        (route['routeName'] ?? 'Route').toString(),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: textDark),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.route,
                              size: 16, color: accentTeal),
                          const SizedBox(width: 4),
                          Text((route['totalDistance'] ?? '-').toString()),
                          const SizedBox(width: 14),
                          const Icon(Icons.timer_outlined,
                              size: 16, color: accentTeal),
                          const SizedBox(width: 4),
                          Text(
                              (route['estimatedDuration'] ?? '-').toString()),
                        ],
                      ),
                      if (route['trafficDelay'] != null &&
                          route['trafficDelay'] != 'N/A')
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Traffic delay: ${route['trafficDelay']}',
                            style: const TextStyle(
                                color: Colors.orange, fontSize: 12),
                          ),
                        ),
                      _navigationPanel(),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UserArrowPainter extends CustomPainter {
  final double headingDeg;

  _UserArrowPainter({required this.headingDeg});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    canvas.drawCircle(
      center,
      24,
      Paint()..color = _kUserArrowBlue.withValues(alpha: 0.20),
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(headingDeg * math.pi / 180.0);

    const double w = 46;
    const double h = 50;
    const double r = 6;

    final arrowPath = Path()
      ..moveTo(0, -h / 2 + r)
      ..quadraticBezierTo(0, -h / 2, r * 0.75, -h / 2 + r * 1.45)
      ..lineTo(w / 2 - r * 0.85, h / 2 - r * 1.65)
      ..quadraticBezierTo(w / 2, h / 2, w / 2 - r * 1.5, h / 2 - r * 0.45)
      ..lineTo(r * 1.0, h * 0.17 + r * 0.65)
      ..quadraticBezierTo(0, h * 0.17, -r * 1.0, h * 0.17 + r * 0.65)
      ..lineTo(-w / 2 + r * 1.5, h / 2 - r * 0.45)
      ..quadraticBezierTo(-w / 2, h / 2, -w / 2 + r * 0.85, h / 2 - r * 1.65)
      ..close();

    canvas.drawPath(
      arrowPath.shift(const Offset(0, 1.5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    canvas.drawPath(
      arrowPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawPath(
      arrowPath,
      Paint()..color = _kUserArrowBlue,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _UserArrowPainter oldDelegate) {
    return oldDelegate.headingDeg != headingDeg;
  }
}
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/api_service.dart';
import '../models/nearby_place.dart';
import 'optimized_route_screen.dart';

class WaypointsScreen extends StatefulWidget {
  final List<String> selectedStops;
  final String travelMode;
  final Map<String, NearbyPlace> selectedPlaces;
  final String initialDestination;

  const WaypointsScreen({
    super.key,
    required this.selectedStops,
    this.selectedPlaces = const {},
    required this.travelMode,
    this.initialDestination = '',
  });

  @override
  State<WaypointsScreen> createState() => _WaypointsScreenState();
}

class _WaypointsScreenState extends State<WaypointsScreen> {
  late final TextEditingController _destinationController;

  double _minRating = 0;
  bool _openNowOnly = true;
  bool _loading = false;

  double? _originLat;
  double? _originLng;
  String _originLabel = 'Detecting your location...';
  bool _detectingLocation = false;

  // ⏱ Loading progress
  int _elapsedSeconds = 0;
  Timer? _elapsedTimer;

  static const double _colomboLat = 6.9271;
  static const double _colomboLng = 79.8612;

  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);
  static const Color orangeAccent = Color(0xFFEA580C);

  @override
  void initState() {
    super.initState();
    _destinationController =
        TextEditingController(text: widget.initialDestination);
    _detectLocation();
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _destinationController.dispose();
    super.dispose();
  }

  void _startLoadingTimer() {
    _elapsedSeconds = 0;
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _loading) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  void _stopLoadingTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }

  Future<void> _detectLocation() async {
    setState(() {
      _detectingLocation = true;
      _originLabel = 'Detecting your location...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setColomboDefault('Location service disabled — using Colombo');
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _setColomboDefault('Location permission denied — using Colombo');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      if (pos.accuracy > 3000) {
        _setColomboDefault(
          'Low accuracy (${pos.accuracy.round()}m) — using Colombo',
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _originLat = pos.latitude;
        _originLng = pos.longitude;
        _originLabel =
            'Current location (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
        _detectingLocation = false;
      });
    } catch (e) {
      debugPrint('Location failed: $e');
      _setColomboDefault('Could not detect location — using Colombo');
    }
  }

  void _setColomboDefault(String reason) {
    if (!mounted) return;
    setState(() {
      _originLat = _colomboLat;
      _originLng = _colomboLng;
      _originLabel = 'Colombo, Sri Lanka ($reason)';
      _detectingLocation = false;
    });
  }

  void _showOriginPicker() {
    final latCtrl = TextEditingController(
      text: (_originLat ?? _colomboLat).toString(),
    );
    final lngCtrl = TextEditingController(
      text: (_originLng ?? _colomboLng).toString(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set Starting Point (Origin)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.my_location, color: accentTeal),
                title: const Text('Use my current location'),
                subtitle: const Text('GPS / device location'),
                onTap: () {
                  Navigator.pop(context);
                  _detectLocation();
                },
              ),
              const Divider(color: borderGrey),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_city, color: accentTeal),
                title: const Text('Colombo, Sri Lanka'),
                subtitle: const Text('Default (6.9271, 79.8612)'),
                onTap: () {
                  Navigator.pop(context);
                  _setColomboDefault('manual selection');
                },
              ),
              const Divider(color: borderGrey),
              const SizedBox(height: 8),
              const Text(
                'Or enter coordinates manually:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: latCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: lngCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentTeal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    final lat = double.tryParse(latCtrl.text.trim());
                    final lng = double.tryParse(lngCtrl.text.trim());
                    if (lat == null ||
                        lng == null ||
                        lat.abs() > 90 ||
                        lng.abs() > 180) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Invalid coordinates'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(context);
                    setState(() {
                      _originLat = lat;
                      _originLng = lng;
                      _originLabel =
                          'Manual (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})';
                    });
                  },
                  child: const Text(
                    'Use these coordinates',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _optimize() async {
    if (widget.selectedStops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No stops selected.')),
      );
      return;
    }

    final lat = _originLat ?? _colomboLat;
    final lng = _originLng ?? _colomboLng;

    setState(() => _loading = true);
    _startLoadingTimer();

    final dest = _destinationController.text.trim();

    final result = await ApiService.optimizeRoute(
      selectedStops: widget.selectedStops,
      selectedPlaces: widget.selectedPlaces.values.map((p) => p.json).toList(),
      travelMode: widget.travelMode,
      initialDestination: dest.isEmpty ? null : dest,
      originLat: lat,
      originLng: lng,
      minRating: _minRating,
      openNowOnly: _openNowOnly,
    );

    _stopLoadingTimer();
    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      final routes = (result['routes'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OptimizedRouteScreen(
            routes: routes,
            warnings: (result['warnings'] as List?) ?? [],
            unresolvedStops: (result['unresolvedStops'] as List?) ?? [],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to optimize route'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Waypoints',
          style: TextStyle(
              color: textDark, fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
        iconTheme: const IconThemeData(color: textDark),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderGrey, height: 1),
        ),
      ),
      body: _loading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: accentTeal),
                    const SizedBox(height: 20),
                    const Text(
                      'Finding nearby places & calculating routes...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textDark,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${widget.selectedStops.length} stop(s) • ${_elapsedSeconds}s elapsed',
                      style: const TextStyle(
                        color: textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'This may take 10-30 seconds depending on Google API response.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textMuted, fontSize: 11.5),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: () {
                        _stopLoadingTimer();
                        Navigator.pop(context);
                      },
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderGrey),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.trip_origin,
                          color: orangeAccent, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Starting Point',
                              style: TextStyle(
                                color: textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _originLabel,
                              style: const TextStyle(
                                color: textDark,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed:
                            _detectingLocation ? null : _showOriginPicker,
                        child: const Text(
                          'Change',
                          style: TextStyle(
                            color: accentTeal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Final Destination (optional)',
                  style: TextStyle(
                      color: textDark,
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _destinationController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: 'e.g. Colombo Fort',
                    prefixIcon: const Icon(Icons.flag, color: accentTeal),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: borderGrey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: borderGrey),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderGrey),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selected Stops',
                        style: TextStyle(
                            color: textDark,
                            fontSize: 14,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: widget.selectedStops
                            .map((s) => Chip(
                                  label: Text(widget.selectedPlaces[s]?.name ?? s,
                                      style: const TextStyle(fontSize: 12)),
                                  backgroundColor: const Color(0xFFE8F4F4),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.directions_car,
                              size: 16, color: textMuted),
                          const SizedBox(width: 6),
                          Text(
                            'Travel Mode: ${widget.travelMode}',
                            style: const TextStyle(
                                color: textMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Text('Min Rating: ',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    Expanded(
                      child: Slider(
                        value: _minRating,
                        min: 0,
                        max: 5,
                        divisions: 10,
                        activeColor: accentTeal,
                        label: _minRating.toStringAsFixed(1),
                        onChanged: (v) => setState(() => _minRating = v),
                      ),
                    ),
                    Text(_minRating.toStringAsFixed(1)),
                  ],
                ),
                SwitchListTile(
                  title: const Text('Open Now Only'),
                  activeColor: accentTeal,
                  value: _openNowOnly,
                  onChanged: (v) => setState(() => _openNowOnly = v),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _optimize,
                    icon: const Icon(Icons.route, color: Colors.white),
                    label: const Text(
                      'Find Optimized Routes',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentTeal,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
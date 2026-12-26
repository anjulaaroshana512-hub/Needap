import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/nearby_place.dart';
import '../services/api_service.dart';

/// Returns the confirmed business, or null if the sheet is dismissed.
class NearbyPlacesSheet extends StatefulWidget {
  final String subcategory;
  final NearbyPlace? current;
  const NearbyPlacesSheet({super.key, required this.subcategory, this.current});

  @override
  State<NearbyPlacesSheet> createState() => _NearbyPlacesSheetState();
}

class _NearbyPlacesSheetState extends State<NearbyPlacesSheet> {
  static const _moveMeters = 300.0;
  static const _minGap = Duration(seconds: 30);
  static const _teal = Color(0xFF0F7F86);

  StreamSubscription<Position>? _sub;
  Timer? _retry;
  Position? _latest, _searched;
  DateTime? _searchedAt;
  List<NearbyPlace> _places = [];
  NearbyPlace? _picked;
  String? _error;
  bool _loading = true, _busy = false, _all = false;

  @override
  void initState() {
    super.initState();
    _picked = widget.current;
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _retry?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw 'Turn on location services to find nearby places.';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw 'Location permission is needed. Allow it in app settings.';
      }
      _latest = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10)),
      );
      if (!mounted) return;
      await _search();
      if (!mounted) return;
      await _sub?.cancel();
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(distanceFilter: 50),
      ).listen((p) {
        if (p.accuracy > 100) return;
        _latest = p;
        _maybeRefresh();
      }, onError: (_) {});
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is String ? e : 'Could not get your location.';
      });
    }
  }

  void _maybeRefresh() {
    final p = _latest!, last = _searched;
    if (_busy || last == null) return;
    if (Geolocator.distanceBetween(
            last.latitude, last.longitude, p.latitude, p.longitude) <
        _moveMeters) {
      return;
    }
    final wait = _minGap - DateTime.now().difference(_searchedAt!);
    if (wait > Duration.zero) {
      _retry?.cancel();
      _retry = Timer(wait, _maybeRefresh);
    } else {
      _search();
    }
  }

  Future<void> _search() async {
    if (_busy) return;
    _busy = true;
    final p = _latest!;
    _searched = p;
    _searchedAt = DateTime.now();
    setState(() => _loading = true);
    final res = await ApiService.getNearbyPlaces(
        lat: p.latitude,
        lng: p.longitude,
        radius: 10000,
        subcategory: widget.subcategory);
    _busy = false;
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['success'] == true) {
        _error = null;
        _places = (res['places'] as List)
            .map((j) => NearbyPlace(Map<String, dynamic>.from(j as Map)))
            .toList();
      } else {
        _error = 'Could not load places. Check your connection.';
      }
    });
  }

  String _details(NearbyPlace p) {
    final j = p.json;
    final m = j['distanceM'] as num?;
    return [
      j['category'],
      if (m != null)
        m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1)} km',
      if (j['rating'] != null) '★ ${j['rating']}',
      if (j['openNow'] != null) j['openNow'] == true ? 'Open' : 'Closed',
      if (j['formattedAddress'] != null) '\n${j['formattedAddress']}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final shown = _places.take(_all ? _places.length : 3).toList();
    final picked = _picked;
    if (picked != null && !shown.any((p) => p.placeId == picked.placeId)) {
      shown.insert(0, NearbyPlace({...picked.json, 'distanceM': null}));
    }
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          ListTile(
            title: Text('Nearby: ${widget.subcategory}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Straight-line distance'),
            trailing: const CloseButton(),
          ),
          if (_loading) const LinearProgressIndicator(color: _teal),
          if (_error != null)
            ListTile(
              leading: const Icon(Icons.error_outline),
              title: Text(_error!),
              trailing:
                  TextButton(onPressed: _start, child: const Text('Retry')),
            ),
          Expanded(
            child: ListView(children: [
              if (!_loading && _error == null && _places.isEmpty)
                const ListTile(title: Text('No places found within 10 km.')),
              for (final p in shown)
                RadioListTile<String>(
                  value: p.placeId,
                  groupValue: _picked?.placeId,
                  activeColor: _teal,
                  title: Text(p.name),
                  subtitle: Text(_details(p)),
                  onChanged: (_) => setState(() => _picked = p),
                ),
              if (!_all && _places.length > 3)
                TextButton(
                  onPressed: () => setState(() => _all = true),
                  child: const Text('Show more'),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: _teal,
                  minimumSize: const Size.fromHeight(46)),
              onPressed: _picked == null
                  ? null
                  : () => Navigator.pop(context, _picked),
              child: const Text('Add to journey'),
            ),
          ),
        ]),
      ),
    );
  }
}
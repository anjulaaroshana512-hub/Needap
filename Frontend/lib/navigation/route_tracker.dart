// Pure Dart (no Flutter, no network) so it can be unit tested.
import 'dart:math' as math;

class GeoPoint {
  final double lat, lng;
  const GeoPoint(this.lat, this.lng);
}

/// A raw reading from the device. [time] drives all timing decisions.
class GpsFix {
  final GeoPoint point;
  final double accuracy; // metres
  final DateTime time;
  const GpsFix(this.point, this.accuracy, this.time);
}

class RouteLeg {
  final double meters, seconds;
  const RouteLeg(this.meters, this.seconds);
}

const double _metersPerDegree = 111195;

double distanceMeters(GeoPoint a, GeoPoint b) {
  final x = (b.lng - a.lng) *
      math.cos((a.lat + b.lat) / 2 * math.pi / 180) *
      _metersPerDegree;
  final y = (b.lat - a.lat) * _metersPerDegree;
  return math.sqrt(x * x + y * y);
}

double bearingDegrees(GeoPoint a, GeoPoint b) {
  final x = (b.lng - a.lng) * math.cos(a.lat * math.pi / 180);
  final y = b.lat - a.lat;
  return (math.atan2(x, y) * 180 / math.pi + 360) % 360;
}

double _angleBetween(double a, double b) =>
    (((a - b) % 360 + 540) % 360 - 180).abs();

/// Drops unusable readings and derives the direction of travel from movement.
/// Device heading is not used: it is often missing on web and when slow.
class GpsFilter {
  static const double maxAccuracy = 50, maxSpeed = 70; // m, m/s
  GpsFix? _last;
  GeoPoint? _anchor;
  int _jumps = 0;
  double? heading;

  /// Whether the reading taken at [time] was the latest one accepted.
  bool accepts(DateTime time) => _last?.time == time;

  bool accept(GpsFix fix) {
    if (fix.accuracy > maxAccuracy) return false;
    final last = _last;
    if (last != null) {
      final secs =
          math.max(1.0, fix.time.difference(last.time).inMilliseconds / 1000);
      final jumped = distanceMeters(last.point, fix.point) / secs > maxSpeed;
      // Three "jumps" in a row means the old position was the wrong one.
      if (jumped && ++_jumps < 3) return false;
    }
    _jumps = 0;
    _last = fix;
    final anchor = _anchor;
    if (anchor == null) {
      _anchor = fix.point;
    } else if (distanceMeters(anchor, fix.point) >=
        math.max(8.0, fix.accuracy / 2)) {
      heading = bearingDegrees(anchor, fix.point);
      _anchor = fix.point;
    }
    return true;
  }
}

/// Follows progress along one route. Create a new one when the route changes.
class RouteTracker {
  final List<GeoPoint> path;
  final List<GeoPoint> stops; // still to visit, in order
  final List<RouteLeg> legs; // one per stop, or empty
  final double totalSeconds;

  final List<double> _cum = [0]; // metres from start to each path point
  final List<double> _legEnd = [];

  int segment = 0;
  double along = 0;
  int reached = 0; // how many of [stops] have been visited
  GeoPoint? matched; // position on the route; the raw fix is never altered
  int _offCount = 0;
  GeoPoint? _offStart;
  DateTime? _offSince, _lastTime;

  RouteTracker({
    required this.path,
    required this.stops,
    this.legs = const [],
    this.totalSeconds = 0,
  }) {
    for (var i = 1; i < path.length; i++) {
      _cum.add(_cum.last + distanceMeters(path[i - 1], path[i]));
    }
    final legTotal = legs.fold(0.0, (s, l) => s + l.meters);
    if (legs.length == stops.length && legTotal > 0) {
      var sum = 0.0;
      for (final l in legs) {
        sum += l.meters;
        _legEnd.add(sum / legTotal * _cum.last);
      }
    }
  }

  double get remainingMeters => math.max(0, _cum.last - along);

  double get remainingSeconds {
    if (_legEnd.isEmpty || reached >= stops.length) {
      return _cum.last == 0 ? 0 : totalSeconds * remainingMeters / _cum.last;
    }
    final start = reached == 0 ? 0.0 : _legEnd[reached - 1];
    final length = _legEnd[reached] - start;
    final left = length <= 0
        ? 0.0
        : ((_legEnd[reached] - along) / length).clamp(0.0, 1.0);
    return legs
        .skip(reached + 1)
        .fold(legs[reached].seconds * left, (s, l) => s + l.seconds);
  }

  /// Returns true when the driver has genuinely left the route.
  bool update(GpsFix fix, double? heading) {
    if (path.length < 2) return false;
    final p = fix.point;
    final gap =
        _lastTime == null ? 0 : fix.time.difference(_lastTime!).inSeconds;
    _lastTime = fix.time;
    // Only look a short way ahead, so overlapping legs or return trips are
    // not skipped. After a signal gap, look further.
    final ahead = math.max(500.0, gap * 35.0);

    var best = double.infinity;
    var bestScore = double.infinity;
    var bestSeg = segment;
    var bestAlong = along;
    GeoPoint bestPoint = path[segment];
    for (var i = math.max(0, segment - 2);
        i < path.length - 1 && _cum[i] <= along + ahead;
        i++) {
      final a = path[i], b = path[i + 1];
      final k = math.cos(p.lat * math.pi / 180);
      final bx = (b.lng - a.lng) * k, by = b.lat - a.lat;
      final len2 = bx * bx + by * by;
      final t = len2 == 0
          ? 0.0
          : (((p.lng - a.lng) * k * bx + (p.lat - a.lat) * by) / len2)
              .clamp(0.0, 1.0);
      final q = GeoPoint(a.lat + by * t, a.lng + (b.lng - a.lng) * t);
      final d = distanceMeters(p, q);
      final against = heading != null &&
          len2 > 0 &&
          _angleBetween(bearingDegrees(a, b), heading) > 135;
      final score = d + (against ? 30 : 0);
      if (score < bestScore) {
        best = d;
        bestScore = score;
        bestSeg = i;
        bestAlong = _cum[i] + (_cum[i + 1] - _cum[i]) * t;
        bestPoint = q;
      }
    }

    final wrongWay = bestScore > best; // on the line, but driving against it
    final off = best > 30 + fix.accuracy || (wrongWay && bestAlong < along - 25);
    if (off) {
      if (_offCount++ == 0) {
        _offStart = p;
        _offSince = fix.time;
      }
      matched = null;
    } else {
      _offCount = 0;
      // Keep the furthest progress while heading backwards, so a U-turn shows.
      if (!(wrongWay && bestAlong < along)) {
        segment = bestSeg;
        along = bestAlong;
      }
      matched = bestPoint;
    }

    while (reached < stops.length) {
      final near = distanceMeters(p, stops[reached]) <= 40;
      // Places set back from the road: arriving at the leg's end counts.
      final legDone = !off && _legEnd.isNotEmpty && along >= _legEnd[reached] - 25;
      if (!near && !legDone) break;
      reached++;
    }

    // Three bad fixes, over 4 s, while actually moving: not just GPS jitter.
    return reached < stops.length &&
        _offCount >= 3 &&
        fix.time.difference(_offSince!).inSeconds >= 4 &&
        distanceMeters(_offStart!, p) >= 15;
  }
}
import 'package:flutter_test/flutter_test.dart';
import 'package:needap/navigation/navigation_session.dart';
import 'package:needap/navigation/route_tracker.dart';

// Local grid around Colombo: metres east (x) and north (y).
GeoPoint at(double x, double y) =>
    GeoPoint(6.9 + y / 111195, 79.86 + x / (111195 * 0.99276));
final t0 = DateTime(2026);
GpsFix fix(int s, double x, double y, [double acc = 8]) =>
    GpsFix(at(x, y), acc, t0.add(Duration(seconds: s)));

// East 500 m to stop 1, then north 500 m to stop 2.
final path = [at(0, 0), at(500, 0), at(500, 500)];
final stops = [at(500, 20), at(520, 500)];
const legs = [RouteLeg(500, 60), RouteLeg(500, 90)];

void main() {
  late List<List<GeoPoint>> requests;
  late bool online;
  NavigationSession session() {
    requests = [];
    online = true;
    return NavigationSession(
      initial: RoutePlan(path, legs, 150),
      allStops: stops,
      onRouteChanged: () {},
      fetch: (origin, heading, remaining) async {
        requests.add(remaining);
        if (!online) throw Exception('offline');
        return requests.length == 1
            ? RoutePlan(path, legs, 150)
            : RoutePlan([
                origin,
                // continue the way the driver is heading, then on to the stops
                if (heading != null && heading > 135 && heading < 225)
                  GeoPoint(origin.lat - 0.02, origin.lng),
                ...remaining,
              ], const [], 100);
      },
    );
  }

  test('driving the route: no reroute, both stops completed in order',
      () async {
    final s = session();
    for (var i = 0; i <= 25; i++) {
      await s.onFix(fix(i * 2, i * 20.0, 6));
    }
    expect(s.completedStops, 1);
    for (var i = 1; i <= 25; i++) {
      await s.onFix(fix(50 + i * 2, 500, i * 20.0));
    }
    expect(s.arrived, true);
    expect(requests.length, 1); // only the initial plan
  });

  test('jitter, poor accuracy and jumps do not reroute', () async {
    final s = session();
    for (var i = 0; i < 20; i++) {
      await s.onFix(fix(i * 2, 100 + (i % 2) * 6.0, (i % 3) * 20.0));
    }
    await s.onFix(fix(50, 100, 400, 200));
    await s.onFix(fix(52, 3000, 3000));
    expect(requests.length, 1);
  });

  test('wrong turn reroutes once and keeps both stops', () async {
    final s = session();
    for (var i = 0; i <= 10; i++) {
      await s.onFix(fix(i * 2, i * 20.0, 0));
    }
    for (var i = 1; i <= 12; i++) {
      await s.onFix(fix(20 + i * 2, 200, -i * 20.0));
    }
    expect(requests.length, 2);
    expect(requests.last.length, 2);
  });

  test('U-turn back along the route reroutes', () async {
    final s = session();
    for (var i = 0; i <= 15; i++) {
      await s.onFix(fix(i * 2, i * 20.0, 0));
    }
    for (var i = 1; i <= 10; i++) {
      await s.onFix(fix(30 + i * 2, 300 - i * 20.0, 0));
    }
    expect(requests.length, 2);
  });

  test('deviation after stop 1 keeps only stop 2', () async {
    final s = session();
    for (var i = 0; i <= 25; i++) {
      await s.onFix(fix(i * 2, i * 20.0, 0));
    }
    for (var i = 1; i <= 12; i++) {
      await s.onFix(fix(50 + i * 2, 500 + i * 20.0, 0));
    }
    expect(requests.last.length, 1);
    expect(requests.last.single, stops[1]);
  });

  test('after a signal gap, progress is picked up without rerouting',
      () async {
    final s = session();
    await s.onFix(fix(0, 0, 0));
    await s.onFix(fix(2, 20, 0));
    await s.onFix(fix(62, 500, 300));
    expect(requests.length, 1);
    expect(s.tracker.remainingMeters, lessThan(210));
  });

  test('API failure keeps the route and backs off', () async {
    final s = session();
    online = false;
    for (var i = 0; i <= 60; i++) {
      await s.onFix(fix(i * 2, i * 5.0, 0));
    }
    expect(s.failed, true);
    expect(s.tracker.path, path);
    expect(requests.length, lessThanOrEqualTo(4)); // 0, 15, 45, 105 s
  });
}
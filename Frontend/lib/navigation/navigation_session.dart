// One active journey: progress, rerouting, traffic refresh. Pure Dart.
import 'dart:math' as math;
import 'route_tracker.dart';

class RoutePlan {
  final List<GeoPoint> path;
  final List<RouteLeg> legs;
  final double seconds;
  const RoutePlan(this.path, this.legs, this.seconds);
}

typedef FetchRoute = Future<RoutePlan?> Function(
    GeoPoint origin, double? heading, List<GeoPoint> stops);

class NavigationSession {
  static const Duration minInterval = Duration(seconds: 15);
  static const Duration maxInterval = Duration(seconds: 120);
  static const Duration trafficRefresh = Duration(minutes: 5);

  final List<GeoPoint> allStops; // the required visiting order, never changed
  final FetchRoute fetch;
  final void Function() onRouteChanged;
  final GpsFilter filter = GpsFilter();

  RouteTracker tracker;
  int _doneBefore = 0; // stops completed on earlier routes
  bool rerouting = false;
  bool failed = false;
  bool _needsPlan = true; // first fix: plan from where the driver really is
  bool _closed = false;
  int _streak = 0; // attempts since we were last on the route
  DateTime? _lastRequest, _lastPlan;

  NavigationSession({
    required RoutePlan initial,
    required this.allStops,
    required this.fetch,
    required this.onRouteChanged,
  }) : tracker = _trackerFor(initial, allStops);

  static RouteTracker _trackerFor(RoutePlan plan, List<GeoPoint> stops) =>
      RouteTracker(
          path: plan.path,
          stops: stops,
          legs: plan.legs,
          totalSeconds: plan.seconds);

  int get completedStops => _doneBefore + tracker.reached;
  List<GeoPoint> get remainingStops => allStops.sublist(completedStops);
  bool get arrived => completedStops >= allStops.length;

  void close() => _closed = true;

  /// Returns false if the reading was too poor to use.
  Future<bool> onFix(GpsFix fix) async {
    if (_closed || !filter.accept(fix)) return false;
    if (arrived) return true; // still a good reading for the map
    final offRoute = tracker.update(fix, filter.heading);
    if (!failed && tracker.matched != null) _streak = 0;

    final stale =
        _lastPlan != null && fix.time.difference(_lastPlan!) >= trafficRefresh;
    if (!arrived && (_needsPlan || offRoute || stale)) await _replan(fix);
    return true;
  }

  Future<void> _replan(GpsFix fix) async {
    if (rerouting) return; // never two requests at once
    var wait = minInterval * (1 << math.max(0, math.min(_streak, 4) - 1));
    if (wait > maxInterval) wait = maxInterval;
    if (_lastRequest != null && fix.time.difference(_lastRequest!) < wait) return;

    rerouting = true;
    _lastRequest = fix.time;
    _streak++;
    final done = completedStops;
    RoutePlan? plan;
    try {
      plan = await fetch(fix.point, filter.heading, remainingStops);
    } catch (_) {
      plan = null; // keep the old route and retry later
    }
    rerouting = false;
    if (_closed) return;
    failed = plan == null || plan.path.length < 2;
    // Discard a reply that is already out of date (a stop was passed meanwhile).
    if (failed || completedStops != done) return;

    _doneBefore = done;
    tracker = _trackerFor(plan!, allStops.sublist(done));
    _needsPlan = false;
    _lastPlan = fix.time;
    onRouteChanged();
  }
}
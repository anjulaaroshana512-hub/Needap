import 'package:flutter/material.dart';
import 'map_screen.dart';
import 'route_summary_screen.dart';

class OptimizedRouteScreen extends StatelessWidget {
  final List<Map<String, dynamic>> routes;
  final List warnings;
  final List unresolvedStops;

  const OptimizedRouteScreen({
    super.key,
    required this.routes,
    this.warnings = const [],
    this.unresolvedStops = const [],
  });

  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    if (routes.isEmpty) {
      return Scaffold(
        backgroundColor: bgGrey,
        appBar: AppBar(title: const Text('Optimized Routes')),
        body: const Center(child: Text('No routes available')),
      );
    }

    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Optimized Routes',
          style: TextStyle(
              color: textDark, fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
        iconTheme: const IconThemeData(color: textDark),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderGrey, height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (warnings.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFBDDBC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Warnings:',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB45309)),
                  ),
                  ...warnings.map(
                      (w) => Text('• $w', style: const TextStyle(fontSize: 12))),
                ],
              ),
            ),
          if (unresolvedStops.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Could not resolve: ${unresolvedStops.join(', ')}',
                style: const TextStyle(color: Colors.red, fontSize: 12.5),
              ),
            ),
          ...routes.map((route) {
            final isBest = route['isBestValue'] == true;
            final waypoints = (route['waypoints'] as List?) ?? [];

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isBest ? accentTeal : borderGrey,
                  width: isBest ? 1.8 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (route['routeName'] ?? 'Route').toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                            color: textDark,
                          ),
                        ),
                      ),
                      if (isBest)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: accentTeal,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Recommended',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.route, size: 18, color: accentTeal),
                      const SizedBox(width: 6),
                      Text(
                        (route['totalDistance'] ?? '-').toString(),
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, color: textDark),
                      ),
                      const SizedBox(width: 18),
                      const Icon(Icons.timer_outlined,
                          size: 18, color: accentTeal),
                      const SizedBox(width: 6),
                      Text(
                        (route['estimatedDuration'] ?? '-').toString(),
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, color: textDark),
                      ),
                    ],
                  ),
                  if (route['trafficDelay'] != null &&
                      route['trafficDelay'] != 'N/A')
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.traffic,
                              size: 16, color: Colors.orange),
                          const SizedBox(width: 6),
                          Text(
                            'Traffic delay: ${route['trafficDelay']}',
                            style: const TextStyle(
                                color: Colors.orange, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Stops:',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: textDark,
                        fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  ...waypoints.asMap().entries.map((e) {
                    final i = e.key;
                    final w = e.value as Map;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: accentTeal,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              (w['name'] ?? '').toString(),
                              style: const TextStyle(
                                  fontSize: 13, color: textDark),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.map, size: 18),
                          label: const Text('View Map'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: accentTeal,
                            side: const BorderSide(color: accentTeal),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MapScreen(
                                  route: route,
                                  allRoutes: routes,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(
                            Icons.receipt_long_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text('Summary',
                              style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentTeal,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RouteSummaryScreen(route: route),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
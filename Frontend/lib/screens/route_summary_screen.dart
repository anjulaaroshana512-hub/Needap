import 'package:flutter/material.dart';
import 'map_screen.dart';

class RouteSummaryScreen extends StatelessWidget {
  final Map<String, dynamic> route;

  const RouteSummaryScreen({super.key, required this.route});

  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final waypoints = (route['waypoints'] as List?) ?? [];

    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Route Summary',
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderGrey),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (route['routeName'] ?? 'Route').toString(),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textDark),
                ),
                const SizedBox(height: 12),
                _row(Icons.route, 'Distance',
                    (route['totalDistance'] ?? '-').toString()),
                _row(Icons.timer_outlined, 'Estimated Time',
                    (route['estimatedDuration'] ?? '-').toString()),
                _row(Icons.traffic, 'Traffic Delay',
                    (route['trafficDelay'] ?? 'N/A').toString()),
                _row(Icons.directions_car, 'Travel Mode',
                    (route['travelMode'] ?? '-').toString()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Stops',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: textDark)),
          const SizedBox(height: 8),
          ...waypoints.asMap().entries.map((e) {
            final i = e.key;
            final w = e.value as Map;
            final name = (w['name'] ?? 'Stop').toString();
            final addr = (w['formattedAddress'] ?? '').toString();
            final rating = w['rating'];
            final openNow = w['openNow'];

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: borderGrey),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: accentTeal,
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12)),
                  ),
                  title: Text(name,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (addr.isNotEmpty)
                        Text(addr,
                            style: const TextStyle(
                                fontSize: 11.5, color: textMuted)),
                      if (rating != null)
                        Text('Rating: $rating ★',
                            style: const TextStyle(fontSize: 11.5)),
                      if (openNow != null)
                        Text(
                          openNow == true ? 'Open now' : 'Closed',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: openNow == true
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.map, color: Colors.white),
              label: const Text('View on Map',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentTeal,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MapScreen(route: route)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accentTeal),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: const TextStyle(color: textMuted, fontSize: 13))),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: textDark, fontSize: 13)),
        ],
      ),
    );
  }
}
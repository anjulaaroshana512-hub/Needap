import 'package:flutter/material.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  // ටෙස්ට් කිරීම සඳහා ඩමී ඩේටා (Dummy Data) ලැයිස්තුව
  final List<Map<String, dynamic>> _pastTrips = [
    {
      'title': 'Morning Errands Route',
      'date': 'Oct 10, 2026',
      'stops': '4 Stops • 14.2 km',
      'duration': '28 min',
      'cost': 'LKR 520',
    },
    {
      'title': 'Supermarket & Bank Run',
      'date': 'Oct 08, 2026',
      'stops': '3 Stops • 9.8 km',
      'duration': '22 min',
      'cost': 'LKR 380',
    },
    {
      'title': 'Weekly Fuel & Pharmacy',
      'date': 'Oct 04, 2026',
      'stops': '2 Stops • 6.5 km',
      'duration': '15 min',
      'cost': 'LKR 250',
    },
    {
      'title': 'University & Office Commute',
      'date': 'Oct 01, 2026',
      'stops': '5 Stops • 18.0 km',
      'duration': '40 min',
      'cost': 'LKR 710',
    },
  ];

  // නිශ්චිත ට්‍රිප් එකක් පමණක් මකා දැමීම සඳහා
  void _deleteTrip(int index) {
    final deletedTrip = _pastTrips[index];
    setState(() {
      _pastTrips.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("'${deletedTrip['title']}' removed from history"),
        backgroundColor: textDark,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: const Text(
          'Trip History',
          style: TextStyle(
            color: textDark,
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderGrey, height: 1),
        ),
      ),
      body: _pastTrips.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.history_rounded, color: textMuted, size: 64),
                  SizedBox(height: 12),
                  Text(
                    'No trip history found',
                    style: TextStyle(color: textMuted, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              itemCount: _pastTrips.length,
              itemBuilder: (context, index) {
                final trip = _pastTrips[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderGrey, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              trip['title']!,
                              style: const TextStyle(
                                color: textDark,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          // වෙන වෙනම ඩිලීට් කිරීම සඳහා අයිකනය
                          InkWell(
                            onTap: () => _deleteTrip(index),
                            borderRadius: BorderRadius.circular(20),
                            child: const Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trip['date']!,
                        style: const TextStyle(
                          color: textMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        trip['stops']!,
                        style: const TextStyle(
                          color: accentTeal,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: borderGrey, height: 1, thickness: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, color: textMuted, size: 15),
                              const SizedBox(width: 4),
                              Text(
                                trip['duration']!,
                                style: const TextStyle(color: textDark, fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              const Icon(Icons.local_gas_station_outlined, color: textMuted, size: 15),
                              const SizedBox(width: 4),
                              Text(
                                trip['cost']!,
                                style: const TextStyle(color: textDark, fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
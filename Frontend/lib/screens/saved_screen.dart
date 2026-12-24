import 'package:flutter/material.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  // Design System Colors
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  // සේව් කළ තැන්වල ලැයිස්තුව
  final List<Map<String, dynamic>> _savedPlaces = [
    {
      'title': 'University of Moratuwa',
      'category': 'Campus • Katubedda',
      'address': 'Bandaranayake Mawatha, Moratuwa',
      'icon': Icons.school_rounded,
    },
    {
      'title': 'Keells Super - Moratuwa',
      'category': 'Supermarket • Grocery',
      'address': 'Galle Road, Moratuwa',
      'icon': Icons.shopping_cart_rounded,
    },
    {
      'title': 'Ceypetco Fuel Station',
      'category': 'Fuel • Station',
      'address': 'Kaduwela Road, Malabe',
      'icon': Icons.local_gas_station_rounded,
    },
    {
      'title': 'Central Hospital Pharmacy',
      'category': 'Medical • Pharmacy',
      'address': 'Main Street, Colombo 07',
      'icon': Icons.local_pharmacy_rounded,
    },
  ];

  void _unsavePlace(int index) {
    final removedPlace = _savedPlaces[index];
    setState(() {
      _savedPlaces.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("'${removedPlace['title']}' removed from saved places"),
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
          'Saved Places',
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
      body: _savedPlaces.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border_rounded, color: textMuted, size: 64),
                  SizedBox(height: 12),
                  Text(
                    'No saved places found',
                    style: TextStyle(color: textMuted, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              itemCount: _savedPlaces.length,
              itemBuilder: (context, index) {
                final place = _savedPlaces[index];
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
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: accentTeal.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(place['icon'] as IconData, color: accentTeal, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              place['title']!,
                              style: const TextStyle(
                                color: textDark,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              place['category']!,
                              style: const TextStyle(
                                color: accentTeal,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              place['address']!,
                              style: const TextStyle(
                                color: textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // මෙහි දැන් _unsavePlace ෆන්ක්ෂන් එක නිවැරදිව කෝල් කර ඇත
                      InkWell(
                        onTap: () => _unsavePlace(index),
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Icon(
                            Icons.bookmark_rounded,
                            color: accentTeal,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
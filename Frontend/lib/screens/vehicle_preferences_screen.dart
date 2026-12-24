import 'package:flutter/material.dart';

class VehiclePreferencesScreen extends StatefulWidget {
  const VehiclePreferencesScreen({super.key});

  @override
  State<VehiclePreferencesScreen> createState() => _VehiclePreferencesScreenState();
}

class _VehiclePreferencesScreenState extends State<VehiclePreferencesScreen> {
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  String _selectedVehicle = 'Car';
  bool _avoidTolls = false;
  bool _preferHighway = true;

  final List<String> _vehicles = ['Car', 'SUV', 'Van', 'Motorbike', 'Three-Wheeler'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Vehicle Preferences',
          style: TextStyle(color: textDark, fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
        iconTheme: const IconThemeData(color: textDark),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderGrey, height: 1),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Primary Vehicle Type',
              style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderGrey, width: 1),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedVehicle,
                  isExpanded: true,
                  items: _vehicles.map((String vehicle) {
                    return DropdownMenuItem<String>(
                      value: vehicle,
                      child: Text(vehicle, style: const TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedVehicle = newValue!;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Routing Preferences',
              style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderGrey, width: 1),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Prefer Highways / Expressways', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Route through toll roads when faster', style: TextStyle(color: textMuted, fontSize: 12)),
                    activeTrackColor: accentTeal,
                    value: _preferHighway,
                    onChanged: (bool value) {
                      setState(() {
                        _preferHighway = value;
                      });
                    },
                  ),
                  const Divider(color: borderGrey, height: 1),
                  SwitchListTile(
                    title: const Text('Avoid Tolls', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Find alternative paths without toll charges', style: TextStyle(color: textMuted, fontSize: 12)),
                    activeTrackColor: accentTeal,
                    value: _avoidTolls,
                    onChanged: (bool value) {
                      setState(() {
                        _avoidTolls = value;
                      });
                    },
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentTeal,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Vehicle preferences saved!'), backgroundColor: accentTeal),
                  );
                },
                child: const Text('Save Preferences', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
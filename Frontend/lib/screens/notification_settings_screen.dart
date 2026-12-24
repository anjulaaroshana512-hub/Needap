import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  bool _pushNotifications = true;
  bool _tripAlerts = true;
  bool _promotionalOffers = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Notification Settings',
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
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderGrey, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Push Notifications', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Receive alerts on your device', style: TextStyle(color: textMuted, fontSize: 12)),
                activeTrackColor: accentTeal,
                value: _pushNotifications,
                onChanged: (val) => setState(() => _pushNotifications = val),
              ),
              const Divider(color: borderGrey, height: 1),
              SwitchListTile(
                title: const Text('Trip & Traffic Alerts', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Get notified about live traffic and navigation updates', style: TextStyle(color: textMuted, fontSize: 12)),
                activeTrackColor: accentTeal,
                value: _tripAlerts,
                onChanged: (val) => setState(() => _tripAlerts = val),
              ),
              const Divider(color: borderGrey, height: 1),
              SwitchListTile(
                title: const Text('Promotional Offers', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Receive discounts and special news', style: TextStyle(color: textMuted, fontSize: 12)),
                activeTrackColor: accentTeal,
                value: _promotionalOffers,
                onChanged: (val) => setState(() => _promotionalOffers = val),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
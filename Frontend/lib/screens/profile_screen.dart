import 'package:flutter/material.dart';
import 'edit_profile_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_security_screen.dart';
import 'vehicle_preferences_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color primaryNavy = Color(0xFF0D2240);
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Widget screen,
  }) {
    return ListTile(
      leading: Icon(icon, color: accentTeal),
      title: Text(
        title,
        style: const TextStyle(
            color: textDark, fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: textMuted),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => screen),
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
          'Profile',
          style: TextStyle(
              color: textDark, fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderGrey, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accentTeal, width: 2),
                color: Colors.white,
              ),
              child: const Icon(Icons.person, color: accentTeal, size: 50),
            ),
            const SizedBox(height: 12),
            const Text(
              'Anjula Aroshana',
              style: TextStyle(
                  color: textDark, fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'anjula@example.com',
              style: TextStyle(color: textMuted, fontSize: 13),
            ),
            const SizedBox(height: 24),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: borderGrey),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _menuItem(context,
                      icon: Icons.edit_rounded,
                      title: 'Edit Profile',
                      screen: const EditProfileScreen()),
                  const Divider(height: 1, color: borderGrey),
                  _menuItem(context,
                      icon: Icons.notifications_rounded,
                      title: 'Notification Settings',
                      screen: const NotificationSettingsScreen()),
                  const Divider(height: 1, color: borderGrey),
                  _menuItem(context,
                      icon: Icons.lock_rounded,
                      title: 'Privacy & Security',
                      screen: const PrivacySecurityScreen()),
                  const Divider(height: 1, color: borderGrey),
                  _menuItem(context,
                      icon: Icons.directions_car_rounded,
                      title: 'Vehicle Preferences',
                      screen: const VehiclePreferencesScreen()),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log Out',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
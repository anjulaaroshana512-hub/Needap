import 'package:flutter/material.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  bool _shareLocation = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Privacy & Security',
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
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderGrey, width: 1),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Share Live Location', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Allow app to access location for navigation', style: TextStyle(color: textMuted, fontSize: 12)),
                    activeTrackColor: accentTeal,
                    value: _shareLocation,
                    onChanged: (val) => setState(() => _shareLocation = val),
                  ),
                  const Divider(color: borderGrey, height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_rounded, color: textDark, size: 22),
                    title: const Text('Change Password', style: TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: textMuted),
                    onTap: () {
                      // පාස්වර්ඩ් මාරු කිරීමේ කේතය මෙහි දැමිය හැක
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
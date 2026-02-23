import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math';


class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  double deviceVolume = 0.5;

  String? guardianEmail;
  String? guardianID;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<String> testAudios = [
    "assets/testaudio/a.mp3",
    "assets/testaudio/s.mp3",
  ];

  static const pastelGreen = Color(0xFF6bfd68);
  static const darkGreen = Color(0xFF36c433);

  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    loadAudioSettings();
    _loadGuardianInfo(); // ✅ Ensure sidebar info is shown
  }

  Future<void> loadAudioSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      deviceVolume = prefs.getDouble('deviceVolume') ?? 0.5;
    });
  }

  Future<void> saveAudioSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('deviceVolume', deviceVolume);
  }

  Future<void> _playTestAudio() async {
    final randomFile = testAudios[Random().nextInt(testAudios.length)];
    await _audioPlayer.stop();
    await _audioPlayer.setVolume(deviceVolume);
    await _audioPlayer.play(AssetSource(randomFile.replaceFirst("assets/", "")));
  }


  Future<void> _loadGuardianInfo() async {
    final prefs = await SharedPreferences.getInstance();
    guardianEmail = prefs.getString('guardianEmail');

    if (guardianEmail != null) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('GUARDIAN')
            .where('email', isEqualTo: guardianEmail)
            .limit(1)
            .get();

        if (snapshot.docs.isNotEmpty) {
          final data = snapshot.docs.first.data();
          setState(() {
            guardianID = data['guardianID']?.toString() ?? 'Unknown';
          });
        } else {
          setState(() {
            guardianID = 'Not Found';
          });
        }
      } catch (e) {
        debugPrint('Error fetching guardianID: $e');
        setState(() {
          guardianID = 'Error';
        });
      }
    }
  }

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  void _showChangePasswordDialog() {
    final TextEditingController passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Change Password"),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: "New Password",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: darkGreen),
            onPressed: () async {
              try {
                await user?.updatePassword(passwordController.text);
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Password updated successfully!"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error: ${e.toString()}"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = user?.email ?? "No email found";

    return Scaffold(
      appBar: AppBar(
        backgroundColor: pastelGreen,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      // ✅ Consistent Sidebar
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: darkGreen),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.person, color: Colors.white, size: 60),
                  const SizedBox(height: 10),
                  const Text(
                    'Welcome!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (guardianEmail != null)
                    Text(
                      guardianEmail!,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  if (guardianID != null)
                    Text(
                      'GuardianID: $guardianID',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.child_care, color: darkGreen),
              title: const Text('Select Child'),
              onTap: () => Navigator.pushNamed(context, '/home'),
            ),
            ListTile(
              leading: const Icon(Icons.manage_accounts, color: darkGreen),
              title: const Text('Manage Child'),
              onTap: () => Navigator.pushNamed(context, '/manageChild'),
            ),
            ListTile(
              leading: const Icon(Icons.manage_accounts, color: darkGreen),
              title: const Text('Tutorial/FAQ'),
              onTap: () => Navigator.pushNamed(context, '/faq'),
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: darkGreen),
              title: const Text('Settings'),
              onTap: () => Navigator.pushNamed(context, '/settings'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: () => logout(context),
            ),
          ],
        ),
      ),

      // ✅ Body
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Center(
                  child: Image.asset(
                    'assets/images/DearPhonicsLogoText.png',
                    height: 80,
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Settings',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),

                Container(
                  decoration: BoxDecoration(
                    color: pastelGreen,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Account Info
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: pastelGreen,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text(
                              "Account Email",
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              email,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: darkGreen,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _showChangePasswordDialog,
                              icon: const Icon(Icons.lock, color: Colors.white),
                              label: const Text(
                                "Change Password",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Music Volume
                      _buildSlider(
                        label: "Sound Volume",
                        value: deviceVolume,
                        onChanged: (v) {
                          setState(() => deviceVolume = v);
                          saveAudioSettings();
                          _playTestAudio(); // 🔊 auto test sound
                        },
                      ),


                      const SizedBox(height: 20),


                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required Function(double) onChanged,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          Slider(
            activeColor: darkGreen,
            inactiveColor: pastelGreen.withOpacity(0.4),
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

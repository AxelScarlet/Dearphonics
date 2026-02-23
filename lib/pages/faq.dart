import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FAQPage extends StatefulWidget {
  const FAQPage({super.key});

  @override
  State<FAQPage> createState() => _FAQPageState();
}

class _FAQPageState extends State<FAQPage> {
  static const pastelGreen = Color(0xFF6bfd68);
  static const darkGreen = Color(0xFF36c433);

  String? guardianEmail;
  String? guardianID;

  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadGuardianInfo();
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
          setState(() => guardianID = 'Not Found');
        }
      } catch (e) {
        debugPrint('Error fetching guardianID: $e');
        setState(() => guardianID = 'Error');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: pastelGreen,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      /// ✅ SAME SIDEBAR AS SETTINGS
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
              leading: const Icon(Icons.help_outline, color: darkGreen),
              title: const Text('Tutorial / FAQ'),
              onTap: () => Navigator.pop(context),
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

      /// ✅ BODY
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/DearPhonicsLogoText.png',
                height: 80,
              ),
              const SizedBox(height: 20),

              const Text(
                'Tutorial & FAQ',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              /// MAIN CONTAINER
              Container(
                padding: const EdgeInsets.all(20),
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
                child: Column(
                  children: [
                    _sectionTitle('Tutorial'),
                    _tutorialItem(
                      Icons.person_add,
                      'Add a Child',
                      'Go to Manage Child and add your child before starting lessons.',
                    ),
                    _tutorialItem(
                      Icons.menu_book,
                      'Start Learning',
                      'Select a lesson and let your child practice phonics interactively.',
                    ),
                    _tutorialItem(
                      Icons.bar_chart,
                      'View Progress',
                      'Parents can monitor learning progress in the Progress page.',
                    ),

                    const SizedBox(height: 24),

                    _sectionTitle('Frequently Asked Questions'),
                    _faqItem(
                      'What is DearPhonics?',
                      'DearPhonics is a phonics learning app for children aged 4–6, especially ESL learners.',
                    ),
                    _faqItem(
                      'Who can use this app?',
                      'Children, parents, teachers, and homeschoolers.',
                    ),
                    _faqItem(
                      'Is internet connection required?',
                      'Internet is required for login and saving learning progress.',
                    ),
                    _faqItem(
                      'Is my child’s data secure?',
                      'Yes, data is securely stored using Firebase.',
                    ),
                    // most frequent question
                    _faqItem(
                      'Why is my speech not recognized by the game and the activity stops?',
                      'This may happen if the microphone permission is not enabled, the environment is too noisy, or the pronunciation is unclear. Please ensure microphone access is allowed, speak clearly, and try again in a quiet place.',
                      highlight: true, // ⭐ MOST FREQUENT
                    ),
                    _faqItem(
                      'Why does the app sometimes fail to detect the correct word?',
                      'The speech recognition may have difficulty detecting single-syllable words. Try adding a simple extra syllable, such as “a” or “the” (for example, say “the snake” instead of just “snake”).',
                      highlight: true, // ⭐ MOST FREQUENT
                    ),


                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// UI HELPERS

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _tutorialItem(IconData icon, String title, String desc) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: pastelGreen,
          child: Icon(icon, color: darkGreen),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(desc),
      ),
    );
  }

  Widget _faqItem(String question, String answer, {bool highlight = false}) {
    return Card(
      color: highlight ? Colors.green.shade200 : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ExpansionTile(
        iconColor: darkGreen,
        collapsedIconColor: darkGreen,
        title: Row(
          children: [
            Expanded(
              child: Text(
                question,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (highlight)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Most Asked',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Text(answer)],
      ),
    );
  }

}

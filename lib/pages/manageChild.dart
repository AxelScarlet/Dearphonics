import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ManageChildPage extends StatefulWidget {
  const ManageChildPage({super.key});

  @override
  State<ManageChildPage> createState() => _ManageChildPageState();
}

class _ManageChildPageState extends State<ManageChildPage> {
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

  @override
  Widget build(BuildContext context) {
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
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  if (guardianID != null)
                    Text(
                      'GuardianID: $guardianID',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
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

      // ✅ Page body
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo
                Center(
                  child: Image.asset(
                    'assets/images/DearPhonicsLogoText.png',
                    height: 80,
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Manage Child',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),

                const Text(
                  'Children Setup',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),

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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // White box
                      Container(
                        width: double.infinity,
                        height: 250,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: guardianID == null
                            ? const Center(child: CircularProgressIndicator())
                            : StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('CHILD')
                              .where('guardianID', isEqualTo: int.parse(guardianID!))
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No child created',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }

                            final children = snapshot.data!.docs;

                            return ListView.builder(
                              itemCount: children.length,
                              itemBuilder: (context, index) {
                                final child = children[index].data() as Map<String, dynamic>;
                                return Container(
                                  margin: const EdgeInsets.symmetric(vertical: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      // Avatar
                                      child['childAvatar'] != null
                                          ? ClipOval(
                                        child: Image.asset(
                                          child['childAvatar'],
                                          width: 50,
                                          height: 50,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                          : const CircleAvatar(
                                        radius: 25,
                                        backgroundColor: Colors.grey,
                                        child: Icon(Icons.child_care, size: 30, color: Colors.white),
                                      ),
                                      const SizedBox(width: 16),

                                      // Username
                                      Expanded(
                                        child: Text(
                                          child['username'] ?? 'Unnamed',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),

                                      // Buttons in 1 row (3 columns)
                                      SizedBox(
                                        width: 150,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // View
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () {
                                                  Navigator.pushNamed(
                                                    context,
                                                    '/viewProgress',
                                                    arguments: child, // pass child data if needed
                                                  );
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.amber,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                ),
                                                child: const Text('View', style: TextStyle(fontSize: 12)),
                                              ),
                                            ),
                                            const SizedBox(width: 4),

                                            // Edit
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () {
                                                  // `children` is a QueryDocumentSnapshot list, so get the doc id:
                                                  final docSnapshot = snapshot.data!.docs[index];

                                                  Navigator.pushNamed(
                                                    context,
                                                    '/editChild',
                                                    arguments: {
                                                      'docId': docSnapshot.id,
                                                      ... (docSnapshot.data() as Map<String, dynamic>),
                                                    },
                                                  );

                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.green,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                ),
                                                child: const Text('Edit', style: TextStyle(fontSize: 12)),
                                              ),
                                            ),
                                            const SizedBox(width: 4),

                                            // Delete
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () async {
                                                  final confirm = await showDialog<bool>(
                                                    context: context,
                                                    builder: (context) => AlertDialog(
                                                      title: const Text('Delete Child'),
                                                      content: const Text('Are you sure you want to delete this child?'),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () => Navigator.pop(context, false),
                                                          child: const Text('Cancel'),
                                                        ),
                                                        TextButton(
                                                          onPressed: () => Navigator.pop(context, true),
                                                          child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                                        ),
                                                      ],
                                                    ),
                                                  );

                                                  if (confirm == true) {
                                                    await FirebaseFirestore.instance
                                                        .collection('CHILD')
                                                        .doc(children[index].id)
                                                        .delete();
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(content: Text('Child deleted successfully')),
                                                    );
                                                  }
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.red,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                ),
                                                child: const Text('Delete', style: TextStyle(fontSize: 12)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );

                              },
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Add Child Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, '/addChild');
                          },
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: const Text(
                            'Add Child',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: darkGreen,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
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
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'LessonType.dart';

class LessonSelectionPage extends StatefulWidget {
  const LessonSelectionPage({super.key});

  @override
  State<LessonSelectionPage> createState() => _LessonSelectionPageState();
}

class _LessonSelectionPageState extends State<LessonSelectionPage> {
  late Map<String, dynamic> childData;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? guardianEmail;
  String? guardianID;

  final List<String> _avatars = [
    'assets/avatars/boy1.png',
    'assets/avatars/boy2.png',
    'assets/avatars/girl1.png',
    'assets/avatars/girl2.png',
  ];

  final List<Map<String, dynamic>> phonicsGroups = [
    {'name': 'Group 1', 'letters': ['s', 'a', 't', 'i', 'p', 'n'], 'color': Color(0xFF6BFD68)},
    {'name': 'Group 2', 'letters': ['ck', 'e', 'h', 'r', 'm','d'], 'color': Color(0xFFFF806B)},
    {'name': 'Group 3', 'letters': ['g', 'o', 'u', 'l', 'f','b'], 'color': Color(0xFFFAB00F)},

    // 🔒 Temporarily hidden groups for future work
    /*
  {'name': 'Group 4', 'letters': ['ai', 'j', 'oa', 'ie', 'ee','or'], 'color': Color(0xFFB39DDB)},
  {'name': 'Group 5', 'letters': ['z', 'w', 'ng', 'v', 'oo','OO'], 'color': Color(0xFFEA98ED)},
  {'name': 'Group 6', 'letters': ['y','x', 'ch', 'sh', 'th','TH' ], 'color': Color(0xFF81D4FA)},
  {'name': 'Group 7', 'letters': ['qu','ou', 'oi', 'ue', 'er', 'ar'], 'color': Color(0xFFFFF59D)},
  */
  ];


  // 🔓 Check if a group is completed (ALL letters ⭐⭐⭐)
  Future<bool> _isGroupCompleted(int groupIndex) async {
    for (final letter in phonicsGroups[groupIndex]['letters']) {
      final stars = await _getCompletionCount(letter);
      if (stars < 3) return false;
    }
    return true;
  }

// 🔓 Check if a group is unlocked
  Future<bool> _isGroupUnlocked(int groupIndex) async {
    if (groupIndex == 0) return true; // Group 1 always unlocked
    return await _isGroupCompleted(groupIndex - 1);
  }

// 🎉 Check and show unlock notification (ONCE)
  Future<void> _checkNewGroupUnlock() async {
    final prefs = await SharedPreferences.getInstance();

    for (int i = 1; i < phonicsGroups.length; i++) {
      final unlocked = await _isGroupUnlocked(i);
      final notifiedKey = 'group_${i}_unlock_notified';

      if (unlocked && !(prefs.getBool(notifiedKey) ?? false)) {
        await prefs.setBool(notifiedKey, true);
        _showUnlockDialog(phonicsGroups[i]['name']);
        break;
      }
    }
  }

// 🎉 Unlock dialog
  void _showUnlockDialog(String groupName) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('🎉 New Group Unlocked!'),
        content: Text('$groupName is now available.\nGreat job! 🌟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }


  @override
  void initState() {
    super.initState();
    _loadGuardianInfo();
  }

  @override
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    childData = args is Map<String, dynamic>
        ? args
        : {'username': 'Unknown', 'childAvatar': null};

    debugPrint('🧩 LessonSelectionPage Loaded');
    debugPrint('🧒 childData received: $childData');

    if (childData['username'] == null) debugPrint('⚠️ childData["username"] is NULL!');
    if (childData['childAvatar'] == null) debugPrint('⚠️ childData["childAvatar"] is NULL!');
    if (childData['childDOB'] == null) debugPrint('⚠️ childData["childDOB"] is NULL!');
    if (childData['childID'] == null) debugPrint('⚠️ childData["childID"] is NULL!');

    _loadAvatarFromFirestore();

    // ✅ Save child data for LessonTypePage
    Future.microtask(() async {
      final prefs = await SharedPreferences.getInstance();
      if (childData['username'] != null) {
        await prefs.setString('childUsername', childData['username']);
      }
      if (childData['childAvatar'] != null) {
        await prefs.setString('childAvatar', childData['childAvatar']);
      }
      if (childData['childDOB'] != null) {
        await prefs.setString('childDOB', childData['childDOB']);
      }
      if (childData['childID'] != null) {
        await prefs.setInt('childID', childData['childID']);
      }
      debugPrint('💾 Child data saved to SharedPreferences: ${childData['username']}');
      _checkNewGroupUnlock();
    });
  }


  Future<void> _loadGuardianInfo() async {
    final prefs = await SharedPreferences.getInstance();
    guardianEmail = prefs.getString('guardianEmail');
    debugPrint('📧 Loaded guardianEmail: $guardianEmail');

    if (guardianEmail != null) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('GUARDIAN')
            .where('email', isEqualTo: guardianEmail)
            .limit(1)
            .get();

        if (snapshot.docs.isNotEmpty) {
          final data = snapshot.docs.first.data();
          guardianID = data['guardianID']?.toString() ?? 'Unknown';
          debugPrint('✅ Found guardianID: $guardianID');
        } else {
          guardianID = 'Not Found';
          debugPrint('⚠️ No GUARDIAN found for this email.');
        }

        setState(() {});
      } catch (e) {
        debugPrint('❌ Error fetching guardianID: $e');
        guardianID = 'Error';
        setState(() {});
      }
    } else {
      debugPrint('⚠️ guardianEmail is NULL in SharedPreferences.');
    }
  }

  Future<void> _loadAvatarFromFirestore() async {
    try {
      if (childData['username'] == null) {
        debugPrint('⚠️ Skipping avatar load — username is null!');
        return;
      }

      final doc = await _firestore.collection('children').doc(childData['username']).get();

      if (doc.exists && doc.data()?['childAvatar'] != null) {
        final newAvatar = doc.data()?['childAvatar'];
        debugPrint('🖼️ Avatar found in Firestore: $newAvatar');
        setState(() {
          childData['childAvatar'] = newAvatar;
        });
      } else {
        debugPrint('⚠️ No avatar found for user: ${childData['username']}');
      }
    } catch (e) {
      debugPrint('❌ Error loading avatar: $e');
    }
  }

  Future<void> _updateAvatar(String avatarPath) async {
    try {
      final username = childData['username'];
      if (username == null) {
        debugPrint('❌ Cannot update avatar — username is null!');
        return;
      }

      await _firestore.collection('children').doc(username).set({
        'childAvatar': avatarPath,
      }, SetOptions(merge: true));

      setState(() {
        childData['childAvatar'] = avatarPath;
      });

      debugPrint('✅ Avatar updated successfully: $avatarPath');
    } catch (e) {
      debugPrint('❌ Error updating avatar: $e');
    }
  }

  void _changeAvatar() {
    debugPrint('🖼️ Opening avatar selection dialog...');
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Select Your Avatar'),
          content: SizedBox(
            height: 200,
            child: GridView.builder(
              itemCount: _avatars.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    debugPrint('🧸 Avatar selected: ${_avatars[index]}');
                    _updateAvatar(_avatars[index]);
                    Navigator.pop(context);
                  },
                  child: CircleAvatar(
                    backgroundImage: AssetImage(_avatars[index]),
                    radius: 35,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> logout(BuildContext context) async {
    debugPrint('🚪 Logging out...');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  Widget buildPhonicsGroup(Map<String, dynamic> group, int groupIndex) {
    return FutureBuilder<bool>(
      future: _isGroupUnlocked(groupIndex),
      builder: (context, snapshot) {
        final unlocked = snapshot.data ?? false;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Opacity(
              opacity: unlocked ? 1 : 0.4,
              child: IgnorePointer(
                ignoring: !unlocked,
                child: Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 25, bottom: 20),
                      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                      decoration: BoxDecoration(
                        color: group['color'],
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: group['letters'].length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 20,
                            crossAxisSpacing: 20,
                          ),
                          itemBuilder: (context, index) {
                            final letter = group['letters'][index];
                            return FutureBuilder<int>(
                              future: _getCompletionCount(letter),
                              builder: (context, snapshot) {
                                final completedCount = snapshot.data ?? 0;
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => LessonTypePage(
                                          lessonLetter: letter,
                                          groupColor: group['color'],
                                        ),
                                      ),
                                    ).then((_) => setState(() {}));
                                  },
                                  child: Column(
                                    children: [
                                      CircleAvatar(
                                        radius: 32,
                                        backgroundColor: Colors.white,
                                        child: Text(
                                          letter.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: List.generate(3, (i) {
                                          return Icon(
                                            i < completedCount
                                                ? Icons.star
                                                : Icons.star_border,
                                            color: Colors.yellow[700],
                                            size: 16,
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 🔒 Lock icon
            if (!unlocked)
              const Positioned.fill(
                child: Center(
                  child: Icon(Icons.lock, size: 60, color: Colors.black54),
                ),
              ),

            // Group title (unchanged)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    group['name'],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }


// Helper function to fetch completion count
  Future<int> _getCompletionCount(String letter) async {
    final prefs = await SharedPreferences.getInstance();
    final childID = prefs.getInt('childID');
    if (childID == null) return 0;

    final lessons = ['Listening', 'Speaking', 'Reading'];
    int completed = 0;

    for (var lesson in lessons) {
      final docID = '${childID}_${letter.toUpperCase()}_$lesson';
      final doc = await FirebaseFirestore.instance.collection('PROGRESS').doc(docID).get();
      if (doc.exists && doc.data()?['isCompleted'] == true) {
        completed++;
      }
    }
    return completed;
  }


  @override
  Widget build(BuildContext context) {
    const pastelGreen = Color(0xFF6bfd68);
    const darkGreen = Color(0xFF36c433);

    debugPrint('🧭 Building LessonSelectionPage UI...');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: pastelGreen,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: GestureDetector(
              onTap: () {
                debugPrint('📊 Navigating to ViewProgress with data: $childData');
                Navigator.pushNamed(
                  context,
                  '/viewProgress',
                  arguments: {
                    'username': childData['username'],
                    'childAvatar': childData['childAvatar'],
                    'childDOB': childData['childDOB'],
                    'childID': childData['childID'],
                  },
                );
              },
              onLongPress: _changeAvatar,
              child: CircleAvatar(
                radius: 22,
                backgroundImage: childData['childAvatar'] != null
                    ? AssetImage(childData['childAvatar'])
                    : null,
                child: childData['childAvatar'] == null
                    ? const Icon(Icons.child_care, color: Colors.white)
                    : null,
              ),
            ),
          ),
        ],
      ),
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
                    ),
                  if (guardianID != null)
                    Text(
                      'GuardianID: $guardianID',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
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
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: List.generate(
              phonicsGroups.length,
                  (i) => buildPhonicsGroup(phonicsGroups[i], i),
            ),
          ),
        ),
      ),
    );
  }
}

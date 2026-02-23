import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ViewProgressPage extends StatelessWidget {
  const ViewProgressPage({super.key});

  // 🔤 Same phonics groups as LessonSelectionPage
  static final List<Map<String, dynamic>> phonicsGroups = [
    {'name': 'Group 1', 'letters': ['s','a','t','i','p','n']},
    {'name': 'Group 2', 'letters': ['ck','e','h','r','m','d']},
    {'name': 'Group 3', 'letters': ['g','o','u','l','f','b']},

    // 🔒 Temporarily hidden groups
    /*
  {'name': 'Group 4', 'letters': ['ai','j','oa','ie','ee','or']},
  {'name': 'Group 5', 'letters': ['z','w','ng','v','oo','OO']},
  {'name': 'Group 6', 'letters': ['y','x','ch','sh','th','TH']},
  {'name': 'Group 7', 'letters': ['qu','ou','oi','ue','er','ar']},
  */
  ];


  // ⭐ Calculate group progress
  Future<Map<String, dynamic>> _getGroupProgress(
      int childID,
      List<String> letters,
      ) async {

    int earnedStars = 0;
    int totalStars = letters.length * 3;
    final lessons = ['Listening', 'Speaking', 'Reading'];

    for (final letter in letters) {
      for (final lesson in lessons) {
        final docID = '${childID}_${letter.toUpperCase()}_$lesson';
        final doc = await FirebaseFirestore.instance
            .collection('PROGRESS')
            .doc(docID)
            .get();

        if (doc.exists && doc.data()?['isCompleted'] == true) {
          earnedStars++;
        }
      }
    }

    return {
      'earned': earnedStars,
      'total': totalStars,
      'percent': totalStars == 0 ? 0.0 : earnedStars / totalStars,
    };
  }

  @override
  Widget build(BuildContext context) {
    final child =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>? ?? {};

    final String name = child['username'] ?? 'Unknown';
    final String? avatar = child['childAvatar'];
    final DateTime? dob = child['childDOB'] != null
        ? DateTime.tryParse(child['childDOB'])
        : null;
    final int? childID = child['childID'];

    const pastelGreen = Color(0xFF6bfd68);
    const darkGreen = Color(0xFF36c433);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: darkGreen,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'View Progress',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Image.asset(
                'assets/images/DearPhonicsLogoText.png',
                height: 80,
              ),
              const SizedBox(height: 20),

              const Text(
                'Child Progress Overview',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 25),

              // 🧒 Child Info Card
              Stack(
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: pastelGreen,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                      child: Column(
                        children: [
                          _buildInfoRow('Name', name),
                          _buildInfoRow(
                            'Date of Birth',
                            dob == null
                                ? 'Not specified'
                                : '${dob.day}/${dob.month}/${dob.year}',
                          ),
                          _buildInfoRow(
                            'Child ID',
                            childID?.toString() ?? 'N/A',
                          ),

                          const Divider(height: 30),

                          const Text(
                            'Group Progress',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (childID != null)
                            Column(
                              children: List.generate(phonicsGroups.length, (i) {
                                final group = phonicsGroups[i];

                                return FutureBuilder<Map<String, dynamic>>(
                                  future: _getGroupProgress(
                                    childID,
                                    List<String>.from(group['letters']),
                                  ),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData) {
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 10),
                                        child: LinearProgressIndicator(),
                                      );
                                    }

                                    final earned = snapshot.data!['earned'];
                                    final total = snapshot.data!['total'];
                                    final percent = snapshot.data!['percent'];

                                    return Container(
                                      margin: const EdgeInsets.symmetric(vertical: 8),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.06),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.green.shade200,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            group['name'],
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 6),

                                          LinearProgressIndicator(
                                            value: percent,
                                            minHeight: 8,
                                            backgroundColor: Colors.grey[300],
                                            color: Colors.green,
                                          ),

                                          const SizedBox(height: 6),
                                          Text(
                                            '⭐ $earned / $total stars • ${(percent * 100).toInt()}%',
                                            style: const TextStyle(fontSize: 14),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // 👤 Avatar
                  Positioned(
                    top: 40,
                    child: Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey[200],
                        border: Border.all(color: Colors.white, width: 6),
                      ),
                      child: avatar == null
                          ? const Icon(Icons.child_care,
                          size: 50, color: Colors.grey)
                          : ClipOval(
                        child: Image.asset(
                          avatar,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          Text(value,
              style: const TextStyle(fontSize: 16, color: Colors.black87)),
        ],
      ),
    );
  }
}

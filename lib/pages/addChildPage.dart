import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddChildPage extends StatefulWidget {
  const AddChildPage({super.key});

  @override
  State<AddChildPage> createState() => _AddChildPageState();
}

class _AddChildPageState extends State<AddChildPage> {
  final _formKey = GlobalKey<FormState>();
  String? _name;
  DateTime? _dob;
  String? _selectedIcon;
  bool _isLoading = false;

  // Example icon list
  final List<String> _iconList = [
    'assets/icons/cat.png',
    'assets/icons/duck.jpg',
    'assets/icons/Giraffe.jpg',
    'assets/icons/Tiger.jpg',
    'assets/icons/orca.jpg',
    'assets/icons/panda.jpg',
  ];

  /// 🧩 Open popup dialog to select icon
  void _openIconSelector() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Select Icon',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: _iconList.length,
            itemBuilder: (context, index) {
              final iconPath = _iconList[index];
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedIcon = iconPath);
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _selectedIcon == iconPath
                          ? Colors.green
                          : Colors.transparent,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    color: Colors.grey[100],
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(iconPath),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// 🧮 Get the next auto-increment childID
  Future<int> _getNextChildID() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('CHILD')
        .orderBy('childID', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return 1; // start from 1
    } else {
      return (snapshot.docs.first['childID'] as int) + 1;
    }
  }

  /// 🧩 Add child details to Firestore
  Future<void> _addChildToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Please log in before adding a child.')),
      );
      return;
    }

    if (_selectedIcon == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an icon.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ✅ Get guardian integer ID
      final guardianQuery = await FirebaseFirestore.instance
          .collection('GUARDIAN')
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (guardianQuery.docs.isEmpty) {
        throw Exception('Guardian record not found.');
      }

      final guardianDoc = guardianQuery.docs.first;
      final guardianID = guardianDoc['guardianID'] as int;

      // ✅ Get next childID
      final nextChildID = await _getNextChildID();

      // ✅ Save to Firestore
      await FirebaseFirestore.instance
          .collection('CHILD')
          .doc(nextChildID.toString()) // doc id optional, but keep unique
          .set({
        'childID': nextChildID,
        'username': _name,
        'childDOB': _dob?.toIso8601String(),
        'childAvatar': _selectedIcon,
        'guardianID': guardianID,
        'guardianUID': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Child added successfully!')),
      );
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Firestore error: ${e.message}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const pastelGreen = Color(0xFF6bfd68);
    const darkGreen = Color(0xFF36c433);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: darkGreen,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Add Child',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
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
                'Create Child Account',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Add child information below',
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 25),

              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  // Outer pastel box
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
                    padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const Text(
                              'Change Icon',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 30),

                            // Name input
                            TextFormField(
                              decoration: InputDecoration(
                                labelText: 'Child Name',
                                filled: true,
                                fillColor: Colors.white,
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: darkGreen,
                                    width: 2.0,
                                  ),
                                ),
                              ),
                              onSaved: (value) => _name = value,
                              validator: (value) =>
                              value == null || value.isEmpty
                                  ? 'Enter child name'
                                  : null,
                            ),
                            const SizedBox(height: 20),

                            // Date picker
                            GestureDetector(
                              onTap: () async {
                                final selected = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime(2020),
                                  firstDate: DateTime(2010),
                                  lastDate: DateTime.now(),
                                );
                                if (selected != null) {
                                  setState(() => _dob = selected);
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  _dob == null
                                      ? 'Select Date of Birth'
                                      : 'DOB: ${_dob!.day}/${_dob!.month}/${_dob!.year}',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),

                            // Submit button
                            ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                if (_formKey.currentState!.validate()) {
                                  _formKey.currentState!.save();
                                  _addChildToFirestore();
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: darkGreen,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14, horizontal: 50),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Text(
                                'Add Child',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Icon selector
                  Positioned(
                    top: 40,
                    child: GestureDetector(
                      onTap: _openIconSelector,
                      child: Container(
                        height: 100,
                        width: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey[200],
                          border: Border.all(color: Colors.white, width: 6),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: _selectedIcon == null
                            ? const Icon(Icons.add_a_photo,
                            size: 40, color: Colors.grey)
                            : ClipOval(
                          child: Image.asset(
                            _selectedIcon!,
                            fit: BoxFit.cover,
                          ),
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
}

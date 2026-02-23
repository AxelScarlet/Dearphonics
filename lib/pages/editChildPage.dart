import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditChildPage extends StatefulWidget {
  const EditChildPage({super.key});

  @override
  State<EditChildPage> createState() => _EditChildPageState();
}

class _EditChildPageState extends State<EditChildPage> {
  final _formKey = GlobalKey<FormState>();
  String? _name;
  DateTime? _dob;
  String? _selectedIcon;
  bool _isLoading = false;
  late String _childDocId;
  bool _isInitialized = false; // ✅ Prevent data reloading after rebuild

  final List<String> _iconList = [
    //default
    'assets/icons/cat.png',
    'assets/icons/duck.jpg',
    'assets/icons/Giraffe.jpg',
    'assets/icons/Tiger.jpg',
    'assets/icons/orca.jpg',
    'assets/icons/panda.jpg',
    //unlockable
    'assets/icons/polarbear.png', // unlocked group 2
    'assets/icons/rabbit.png', // unlocked group 3
    'assets/icons/lion.png', // unlocked group 4
    'assets/icons/fox.jpg', // unlocked group 5
    'assets/icons/hamster.jpg', // unlocked group 6
    'assets/icons/dragon.jpg', // unlocked group 7
  ];

  List<String> _availableIcons = [];

  // 📘 Phonics group definitions
  final List<Map<String, dynamic>> phonicsGroups = [
    {'group': 1, 'letters': ['s','a','t','i','p','n']},
    {'group': 2, 'letters': ['ck','e','h','r','m','d']},
    {'group': 3, 'letters': ['g','o','u','l','f','b']},
    {'group': 4, 'letters': ['ai','j','oa','ie','ee','or']},
    {'group': 5, 'letters': ['z','w','ng','v','oo','OO']},
    {'group': 6, 'letters': ['y','x','ch','sh','th','TH']},
    {'group': 7, 'letters': ['qu','ou','oi','ue','er','ar']},
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInitialized) return; // ✅ only run once
    _isInitialized = true;

    final args = ModalRoute.of(context)!.settings.arguments;
    if (args == null) return;

    final child = (args as Map<String, dynamic>);
    _childDocId = child['docId']?.toString() ??
        child['id']?.toString() ??
        child['childID']?.toString() ??
        '';

    _name = child['username'] as String?;
    _selectedIcon = child['childAvatar'] as String?;
    if (child['childDOB'] != null) {
      try {
        _dob = DateTime.tryParse(child['childDOB'] as String);
      } catch (_) {
        _dob = null;
      }
    }

    print('🟢 [INIT] Loaded child data:');
    print('   docId=$_childDocId');
    print('   name=$_name');
    print('   dob=$_dob');
    print('   avatar=$_selectedIcon');
  }

  Future<String?> _openIconSelector() async {
    print('🟡 [DIALOG] Opening icon selector...');
    return await showDialog<String>(
      context: context,
      builder: (context) {
        String? tempSelected = _selectedIcon;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Select Icon',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _iconList.length,
                  itemBuilder: (context, index) {
                    final iconPath = _iconList[index];
                    final isSelected = tempSelected == iconPath;
                    return GestureDetector(
                      onTap: () {
                        setStateDialog(() {
                          tempSelected = iconPath;
                        });
                        print('🟣 [DIALOG] Selected icon: $iconPath');
                        Navigator.pop(context, iconPath);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected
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
            );
          },
        );
      },
    );
  }

  Future<void> _updateChild() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    print('🔵 [UPDATE] Starting Firestore update...');
    print('   docId=$_childDocId');
    print('   name=$_name');
    print('   dob=$_dob');
    print('   avatar=$_selectedIcon');

    if (_childDocId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid child document id.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('CHILD')
          .doc(_childDocId)
          .update({
        'username': _name,
        'childDOB': _dob?.toIso8601String(),
        'childAvatar': _selectedIcon,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ [UPDATE] Firestore update successful!');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('✅ Child updated successfully!')));
        Navigator.pop(context);
      }
    } catch (e) {
      print('❌ [ERROR] Firestore update failed: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
        title: const Text('Edit Child', style: TextStyle(color: Colors.white)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Center(
                  child: Image.asset('assets/images/DearPhonicsLogoText.png',
                      height: 80)),
              const SizedBox(height: 20),
              const Text('Edit Child Information',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text('Update details below',
                  style: TextStyle(fontSize: 16, color: Colors.black54)),
              const SizedBox(height: 25),
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: pastelGreen,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4))
                      ],
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
                    child: Container(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(25)),
                      padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const Text('Change Icon',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87)),
                            const SizedBox(height: 30),
                            TextFormField(
                              initialValue: _name,
                              decoration: InputDecoration(
                                labelText: 'Child Name',
                                filled: true,
                                fillColor: Colors.white,
                                enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    borderSide: BorderSide(
                                        color: Colors.grey.shade300,
                                        width: 1.5)),
                                focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    borderSide: const BorderSide(
                                        color: darkGreen, width: 2.0)),
                              ),
                              onSaved: (v) => _name = v,
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Enter child name'
                                  : null,
                            ),
                            const SizedBox(height: 20),
                            GestureDetector(
                              onTap: () async {
                                final selected = await showDatePicker(
                                  context: context,
                                  initialDate: _dob ?? DateTime(2020),
                                  firstDate: DateTime(2010),
                                  lastDate: DateTime.now(),
                                );
                                if (selected != null) {
                                  print(
                                      '🟠 [DATE] Selected new DOB: $selected');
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
                                        color: Colors.grey.shade300)),
                                child: Text(
                                  _dob == null
                                      ? 'Select Date of Birth'
                                      : 'DOB: ${_dob!.day}/${_dob!.month}/${_dob!.year}',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                            const SizedBox(height: 30),
                            ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                if (_formKey.currentState!.validate()) {
                                  _formKey.currentState!.save();
                                  await _updateChild();
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: darkGreen,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(20)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14, horizontal: 50)),
                              child: _isLoading
                                  ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                                  : const Text('Update Child',
                                  style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ✅ Avatar circle with debug logs
                  Positioned(
                    top: 40,
                    child: GestureDetector(
                      onTap: () async {
                        print('🟢 [ICON] Avatar tapped. Opening selector...');
                        final selected = await _openIconSelector();
                        print('🔵 [ICON] Dialog returned: $selected');
                        if (selected != null) {
                          setState(() {
                            _selectedIcon = selected;
                            print(
                                '🟢 [ICON] _selectedIcon updated: $_selectedIcon');
                          });
                        } else {
                          print('⚪ [ICON] No selection made.');
                        }
                      },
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
                            )
                          ],
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _selectedIcon == null
                              ? const Icon(Icons.add_a_photo,
                              key: ValueKey('default'),
                              size: 40,
                              color: Colors.grey)
                              : ClipOval(
                            key: ValueKey(_selectedIcon),
                            child: Image.asset(
                              _selectedIcon!,
                              fit: BoxFit.cover,
                              width: 100,
                              height: 100,
                            ),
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

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';

import 'ListeningLesson.dart';
import 'ReadingLesson.dart';
import 'SpeakingLesson.dart';

class LessonTypePage extends StatefulWidget {
  final String lessonLetter;
  final Color groupColor;

  const LessonTypePage({
    super.key,
    required this.lessonLetter,
    required this.groupColor,
  });

  @override
  State<LessonTypePage> createState() => _LessonTypePageState();
}

class _LessonTypePageState extends State<LessonTypePage> {
  final AudioPlayer player = AudioPlayer();
  double _scale = 1.0;

  bool _listeningCompleted = false;
  bool _readingCompleted = false;
  bool _speakingCompleted = false;

  @override
  void initState() {
    super.initState();
    _loadStatuses();
  }

  Future<void> _loadStatuses() async {
    await _loadListeningStatus();
    await _loadReadingStatus();
    await _loadSpeakingStatus();
  }

  Future<int?> _getChildID() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('childID');
  }

  Future<void> _loadListeningStatus() async {
    final childID = await _getChildID();
    if (childID == null) return;

    final lessonID = '${widget.lessonLetter.toUpperCase()}_Listening';
    final doc = await FirebaseFirestore.instance
        .collection('PROGRESS')
        .doc('${childID}_$lessonID')
        .get();

    if (doc.exists) {
      setState(() {
        _listeningCompleted = doc.data()?['isCompleted'] == true;
      });
    }
  }

  Future<void> _loadReadingStatus() async {
    final childID = await _getChildID();
    if (childID == null) return;

    final lessonID = '${widget.lessonLetter.toUpperCase()}_Reading';
    final doc = await FirebaseFirestore.instance
        .collection('PROGRESS')
        .doc('${childID}_$lessonID')
        .get();

    if (doc.exists) {
      setState(() {
        _readingCompleted = doc.data()?['isCompleted'] == true;
      });
    }
  }

  Future<void> _loadSpeakingStatus() async {
    final childID = await _getChildID();
    if (childID == null) return;

    final lessonID = '${widget.lessonLetter.toUpperCase()}_Speaking';
    final doc = await FirebaseFirestore.instance
        .collection('PROGRESS')
        .doc('${childID}_$lessonID')
        .get();

    if (doc.exists) {
      setState(() {
        _speakingCompleted = doc.data()?['isCompleted'] == true;
      });
    }
  }

  void _playBounce() {
    setState(() => _scale = 0.85);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) setState(() => _scale = 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: widget.groupColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: SingleChildScrollView(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 25),
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                  decoration: BoxDecoration(
                    color: widget.groupColor,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      GestureDetector(
                        onTap: () async {
                          _playBounce();
                          final letter = widget.lessonLetter.toLowerCase();
                          await player.play(AssetSource("testaudio/$letter.mp3"));
                        },
                        child: AnimatedScale(
                          scale: _scale,
                          duration: const Duration(milliseconds: 150),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 15),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Text(
                              widget.lessonLetter.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      buildLessonButton(context, 'Listening'),
                      const SizedBox(height: 20),
                      buildLessonButton(context, 'Pronounciation'),
                      const SizedBox(height: 20),
                      buildLessonButton(context, 'Reading'),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Text(
                        'Choose Activity',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildLessonButton(BuildContext context, String label) {
    final isListening = label == 'Listening';
    final isReading = label == 'Reading';
    final isSpeaking = label == 'Pronounciation';

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        onPressed: () {
          if (isListening) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ListeningLesson(
                  lessonLetter: widget.lessonLetter,
                  groupColor: widget.groupColor,
                ),
              ),
            ).then((_) => _loadListeningStatus());
          } else if (isSpeaking) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SpeakingLesson(
                  lessonLetter: widget.lessonLetter,
                  groupColor: widget.groupColor,
                ),
              ),
            ).then((_) => _loadSpeakingStatus());
          } else if (isReading) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReadingLesson(
                  lessonLetter: widget.lessonLetter,
                  groupColor: widget.groupColor,
                ),
              ),
            ).then((_) => _loadReadingStatus());
          }
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (isListening && _listeningCompleted) ...[
              const SizedBox(width: 10),
              const Icon(Icons.check_circle, color: Colors.green),
            ],
            if (isReading && _readingCompleted) ...[
              const SizedBox(width: 10),
              const Icon(Icons.check_circle, color: Colors.green),
            ],
            if (isSpeaking && _speakingCompleted) ...[
              const SizedBox(width: 10),
              const Icon(Icons.check_circle, color: Colors.green),
            ],
          ],
        ),
      ),
    );
  }
}

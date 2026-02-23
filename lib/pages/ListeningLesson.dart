import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/listening_lessons.dart';

class ListeningLesson extends StatefulWidget {
  final String lessonLetter;
  final Color groupColor;

  const ListeningLesson({
    super.key,
    required this.lessonLetter,
    required this.groupColor,
  });

  @override
  State<ListeningLesson> createState() => _ListeningLessonState();
}

class _ListeningLessonState extends State<ListeningLesson> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int? _childID;

  double _progress = 0.0;
  double _progressIncrement = 0.0;

  int _currentQuestionIndex = 0;
  List<Map<String, dynamic>> _questions = [];

  String _questionText = '';
  String _audioFile = '';
  List<String> _options = [];
  String _correctAnswer = '';

  String _selectedAnswer = '';
  bool _showFeedback = false;

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadChildData();
    _loadLesson();
  }

  void _initTts() {
    _tts.setLanguage("en-US");
    _tts.setSpeechRate(0.45);
    _tts.setPitch(1.0);
  }

  Future<void> _loadChildData() async {
    final prefs = await SharedPreferences.getInstance();
    _childID = prefs.getInt('childID');
  }

  void _loadLesson() {
    final lessonID = '${widget.lessonLetter.toUpperCase()}_Listening';
    _questions = listeningLessons[lessonID] ?? [];

    if (_questions.isNotEmpty) {
      _progressIncrement = 100 / _questions.length;
      _loadQuestion(0);
    }
  }

  void _loadQuestion(int index) {
    final q = _questions[index];
    setState(() {
      _selectedAnswer = '';
      _showFeedback = false;
      _questionText = q['question'] ?? '';
      _audioFile = q['audioFile'] ?? '';
      _correctAnswer = q['correctAnswer'] ?? '';
      _options = List<String>.from(q['options'] ?? [])..shuffle();
    });

    _playAudioOrTts();
  }

  Future<void> _playAudioOrTts() async {
    await _audioPlayer.stop();
    await _tts.stop();

    if (_audioFile.isNotEmpty && await _assetExists(_audioFile)) {
      try {
        await _audioPlayer.play(
          _audioFile.startsWith('http')
              ? UrlSource(_audioFile)
              : AssetSource(_audioFile),
        );
      } catch (_) {}
    } else {
      await _tts.speak(_correctAnswer);
    }
  }

  Future<bool> _assetExists(String path) async {
    try {
      await rootBundle.load(path);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _checkAnswer(String selectedWord) async {
    if (_showFeedback) return;

    setState(() {
      _selectedAnswer = selectedWord;
      _showFeedback = true;
    });

    await _audioPlayer.stop();
    await _tts.stop();

    final bool isCorrect = selectedWord == _correctAnswer;

    try {
      await _sfxPlayer.play(
        AssetSource(isCorrect ? 'audio/correct.mp3' : 'audio/wrong.mp3'),
      );
      await _sfxPlayer.onPlayerComplete.first;
    } catch (_) {}

    // ✅ NO MARK DEDUCTION
    if (isCorrect) {
      setState(() {
        _progress += _progressIncrement;
        _progress = _progress.clamp(0, 100);
      });
    }

    await Future.delayed(const Duration(milliseconds: 600));

    if (_currentQuestionIndex < _questions.length - 1) {
      _currentQuestionIndex++;
      _loadQuestion(_currentQuestionIndex);
    } else {
      final score = _progress.toInt();
      await _updateProgressInFirestore(score);
      await _showResultDialog(score);
    }
  }

  Future<void> _updateProgressInFirestore(int score) async {
    if (_childID == null) return;

    final lessonID = '${widget.lessonLetter.toUpperCase()}_Listening';
    final ref =
    _firestore.collection('PROGRESS').doc('${_childID}_$lessonID');

    final snap = await ref.get();
    final prevScore = snap.data()?['progressPercent'] ?? 0;

    if (prevScore >= score) return;

    await ref.set({
      'childID': _childID,
      'lessonID': lessonID,
      'lessonName': '${widget.lessonLetter} Listening',
      'lessonType': 'Listening',
      'lessonGroup': widget.lessonLetter,
      'progressPercent': score,
      'isCompleted': score >= 50,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _showResultDialog(int score) async {
    IconData icon;
    Color color;
    String message;

    if (score >= 80) {
      icon = Icons.emoji_events;
      color = Colors.green;
      message = 'Excellent!';
    } else if (score >= 50) {
      icon = Icons.thumb_up;
      color = Colors.orange;
      message = 'Good try!';
    } else {
      icon = Icons.sentiment_dissatisfied;
      color = Colors.red;
      message = 'Try again!';
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 70, color: color),
              const SizedBox(height: 15),
              Text(message,
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: color)),
              const SizedBox(height: 10),
              Text('Your score: $score%',
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 25),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.groupColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Back to Lessons',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackOverlay() {
    if (!_showFeedback) return const SizedBox.shrink();
    final isCorrect = _selectedAnswer == _correctAnswer;

    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Icon(
        isCorrect ? Icons.check_circle : Icons.cancel,
        size: 120,
        color: isCorrect ? Colors.greenAccent : Colors.redAccent,
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _sfxPlayer.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: widget.groupColor,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                LinearProgressIndicator(
                  value: _progress / 100,
                  minHeight: 10,
                  color: widget.groupColor,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.volume_up,
                          size: 40, color: widget.groupColor),
                      onPressed: _playAudioOrTts,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Question ${_currentQuestionIndex + 1}/${_questions.length}\n$_questionText',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    children: _options.map((word) {
                      Color bg = Colors.white;
                      Color text = Colors.black;

                      if (_showFeedback && word == _selectedAnswer) {
                        bg = word == _correctAnswer
                            ? Colors.green
                            : Colors.red;
                        text = Colors.white;
                      }

                      return GestureDetector(
                        onTap: () => _checkAnswer(word),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.black26),
                          ),
                          child: Text(
                            word,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: text),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          _buildFeedbackOverlay(),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/reading_lessons.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/services.dart';

class ReadingLesson extends StatefulWidget {
  final String lessonLetter;
  final Color groupColor;

  const ReadingLesson({
    super.key,
    required this.lessonLetter,
    required this.groupColor,
  });

  @override
  State<ReadingLesson> createState() => _ReadingLessonState();
}

class _ReadingLessonState extends State<ReadingLesson> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterTts _tts = FlutterTts();

  String? _childUsername;
  int? _childID;

  late List<Map<String, dynamic>> _questions;
  List<Map<String, dynamic>> _wrongQuestions = [];
  int _currentIndex = 0;

  double _progress = 0.0;
  double _progressStep = 0.0;

  String _selectedAnswer = '';
  bool _showFeedback = false;
  bool _isRetryRound = false;
  late List<String> _shuffledOptions;

  String _animatedText = '';
  bool _isTyping = false;

  // ------------------- INIT -------------------
  @override
  void initState() {
    super.initState();
    _initChildLikeTts(); // 👶 child-friendly voice
    _loadChildData();
    _loadLesson();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _tts.stop();
    super.dispose();
  }

  // ------------------- CHILD-LIKE TTS -------------------
  Future<void> _initChildLikeTts() async {
    await _tts.setLanguage('en-US');

    // 👶 Tuned for kids (4–6 years)
    await _tts.setSpeechRate(0.42); // slower & clearer
    await _tts.setPitch(1.25);      // higher pitch = child-like
    await _tts.setVolume(1.0);
    await _tts.setQueueMode(1);

    // 🎤 Try to select friendly / female voice (best on Android)
    try {
      final voices = await _tts.getVoices;
      for (var v in voices) {
        final name = (v['name'] ?? '').toString().toLowerCase();
        if (name.contains('female') ||
            name.contains('girl') ||
            name.contains('child')) {
          await _tts.setVoice(v);
          break;
        }
      }
    } catch (_) {}
  }

  // ------------------- ASSET CHECK -------------------
  Future<bool> _assetExists(String path) async {
    try {
      await rootBundle.load(path);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------- LOAD CHILD DATA -------------------
  Future<void> _loadChildData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _childUsername = prefs.getString('childUsername');
      _childID = prefs.getInt('childID');
    });
  }

  // ------------------- TYPEWRITER EFFECT -------------------
  void _startTypewriter(String fullText) async {
    _animatedText = '';
    _isTyping = true;

    for (int i = 0; i < fullText.length; i++) {
      await Future.delayed(const Duration(milliseconds: 30));
      if (!mounted) return;
      setState(() {
        _animatedText += fullText[i];
      });
    }

    _isTyping = false;
  }

  // ------------------- LOAD LESSON -------------------
  void _loadLesson() {
    _questions =
        readingLessons['${widget.lessonLetter.toUpperCase()}_Story'] ??
            readingLessons['S_Story'] ??
            [];

    if (_questions.isNotEmpty) {
      _progressStep = 100 / _questions.length;
      _loadQuestion(0);
    }
  }

  // ------------------- LOAD QUESTION -------------------
  void _loadQuestion(int index) {
    if (index >= _questions.length) return;
    final q = _questions[index];

    setState(() {
      _selectedAnswer = '';
      _showFeedback = false;
      _shuffledOptions = List<String>.from(q['options'] ?? [])..shuffle();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startTypewriter(q['storyText'] ?? '');
    });

    _playPreAudio(q['preAudio'] ?? '');
  }

  // ------------------- AUDIO (PRE) -------------------
  Future<void> _playPreAudio(String file) async {
    await _audioPlayer.stop();
    await _tts.stop();

    final q = _questions[_currentIndex];
    final assetPath = 'reading_audio/preAudio/$file';

    if (file.isNotEmpty && await _assetExists(assetPath)) {
      try {
        await _audioPlayer.play(AssetSource(assetPath));
        await _audioPlayer.onPlayerComplete.first;
      } catch (_) {}
    } else {
      // 🔊 Fallback: child-like TTS
      await _tts.speak(q['question'] ?? '');
    }
  }

  // ------------------- AUDIO (POST) -------------------
  Future<void> _playPostAudio(String file) async {
    await _audioPlayer.stop();
    await _tts.stop();

    final q = _questions[_currentIndex];
    final assetPath = 'reading_audio/postAudio/$file';

    if (file.isNotEmpty && await _assetExists(assetPath)) {
      try {
        await _audioPlayer.play(AssetSource(assetPath));
        await _audioPlayer.onPlayerComplete.first;
      } catch (_) {}
    } else {
      // 🔊 Fallback: speak correct answer clearly
      await _tts.speak(q['correctAnswer'] ?? '');
    }
  }

  // ------------------- ANSWER CHECK -------------------
  void _checkAnswer(String answer) async {
    if (_showFeedback || _isTyping) return;

    final currentQuestion = _questions[_currentIndex];
    final isCorrect = answer == currentQuestion['correctAnswer'];

    setState(() {
      _selectedAnswer = answer;
      _showFeedback = true;
      if (isCorrect) {
        _progress += _progressStep;
        _progress = _progress.clamp(0, 100);
      }
    });

    if (isCorrect) {
      await _playPostAudio(currentQuestion['postAudio'] ?? '');
    } else {
      _wrongQuestions.add(currentQuestion);
      await Future.delayed(const Duration(milliseconds: 500));
    }

    await Future.delayed(const Duration(milliseconds: 600));

    if (_currentIndex < _questions.length - 1) {
      _currentIndex++;
      _loadQuestion(_currentIndex);
    } else if (_wrongQuestions.isNotEmpty && !_isRetryRound) {
      _isRetryRound = true;
      _questions = List.from(_wrongQuestions);
      _wrongQuestions.clear();
      _currentIndex = 0;
      _loadQuestion(0);
    } else {
      if (_childID == null) await _loadChildData();
      final score = _progress.toInt();
      await _updateProgressInFirestore(score);
      _showResultDialog(score);
    }
  }

  // ------------------- FIRESTORE UPDATE -------------------
  Future<void> _updateProgressInFirestore(int score) async {
    if (_childID == null) return;

    final lessonID = '${widget.lessonLetter.toUpperCase()}_Reading';

    try {
      final progressRef = _firestore
          .collection('PROGRESS')
          .doc('${_childID}_$lessonID');

      await progressRef.set({
        'childID': _childID,
        'lessonID': lessonID,
        'lessonName': '${widget.lessonLetter.toUpperCase()} Reading',
        'lessonType': 'Reading',
        'lessonGroup': widget.lessonLetter.toUpperCase(),
        'progressPercent': score,
        'isCompleted': score >= 50,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore Error: $e');
    }
  }

  // ------------------- RESULT DIALOG -------------------
  Future<void> _showResultDialog(int score) async {
    IconData icon;
    Color color;
    String message;

    if (score >= 80) {
      message = 'Excellent!';
      icon = Icons.emoji_events;
      color = Colors.green;
    } else if (score >= 50) {
      message = 'Good try!';
      icon = Icons.thumb_up;
      color = Colors.orange;
    } else {
      message = 'Try again!';
      icon = Icons.sentiment_dissatisfied;
      color = Colors.red;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 70),
            const SizedBox(height: 16),
            Text(message,
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color)),
            const SizedBox(height: 8),
            Text("Score: $score%", style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.groupColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Back to Lessons',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------- BUILD -------------------
  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: widget.groupColor,
          title: const Text('No Lesson'),
        ),
        body: const Center(child: Text('Lesson data not found')),
      );
    }

    final q = _questions[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: widget.groupColor,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(
                  value: _progress / 100,
                  backgroundColor: Colors.grey.shade300,
                  color: widget.groupColor,
                  minHeight: 10,
                ),
                const SizedBox(height: 16),
                if ((q['storyTitle'] ?? '').isNotEmpty)
                  Text(q['storyTitle'],
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Text(_animatedText,
                    style: const TextStyle(fontSize: 18, height: 1.5),
                    textAlign: TextAlign.justify),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(q['question'] ?? '',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.2,
                  children: _shuffledOptions.map((option) {
                    return ElevatedButton(
                      onPressed: () => _checkAnswer(option),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Colors.black26),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                      child: Text(option,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          if (_showFeedback)
            Container(
              color: Colors.black54,
              alignment: Alignment.center,
              child: Icon(
                _selectedAnswer == q['correctAnswer']
                    ? Icons.check_circle
                    : Icons.cancel,
                size: 120,
                color: _selectedAnswer == q['correctAnswer']
                    ? Colors.greenAccent
                    : Colors.redAccent,
              ),
            ),
        ],
      ),
    );
  }
}

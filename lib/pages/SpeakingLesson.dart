import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:string_similarity/string_similarity.dart';
import '../data/speaking_lessons.dart';

class SpeakingLesson extends StatefulWidget {
  final String lessonLetter;
  final Color groupColor;

  const SpeakingLesson({
    super.key,
    required this.lessonLetter,
    required this.groupColor,
  });

  @override
  State<SpeakingLesson> createState() => _SpeakingLessonState();
}

class _SpeakingLessonState extends State<SpeakingLesson> {
  double _progress = 0.0;
  bool _isCompleted = false;
  bool _isListening = false;
  bool _showFeedback = false;
  bool _correctFeedback = false;
  bool _handledThisAttempt = false;

  int _currentIndex = 0;
  int _wrongAttempts = 0;
  int _notDetectedAttempts = 0;


  int? _childID;
  String? _lessonID;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late stt.SpeechToText _speech;
  final FlutterTts _flutterTts = FlutterTts();

  String _spokenText = '';
  Map<String, dynamic>? _lessonData;

  // 🔍 Debug values
  double _similarityScore = 0.0;
  String _matchedBy = '';

  final Map<String, List<String>> _phonicsMap = {
    'ck': ['k', 'kick', 'cake'],
    'sh': ['sh', 'she', 'shoe'],
    'th': ['th', 'the', 'three'],
    'ng': ['ng', 'ring', 'sing'],
    'oo': ['oo', 'two', 'you'],
    'ai': ['ai', 'eye', 'I'],
    'oa': ['oa', 'go', 'boat'],
    'ee': ['ee', 'see', 'me'],
    'or': ['or', 'for', 'door'],
  };

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _loadChild();
    _setupLesson();
  }

  Future<void> _loadChild() async {
    final prefs = await SharedPreferences.getInstance();
    _childID = prefs.getInt('childID');
  }

  void _setupLesson() {
    _lessonID = '${widget.lessonLetter.toUpperCase()}_Speaking';
    _lessonData = speakingLessons[_lessonID];
    setState(() {});
  }

  // 🔊 Speak reference word
  Future<void> _speakReference() async {
    if (_lessonData == null) return;
    final word = _lessonData!['questions'][_currentIndex]['word'];
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.speak(word);
  }

  Future<void> _startLesson() async {
    await _speakReference();
    await Future.delayed(const Duration(milliseconds: 800));
    await _startListening();
  }

  Future<void> _startListening() async {
    final available = await _speech.initialize(
      onError: (error) {
        if (!mounted) return;
        setState(() => _isListening = false);
      },
    );

    if (!available) return;
    if (!mounted) return;

    setState(() {
      _spokenText = '';
      _similarityScore = 0;
      _matchedBy = '';
      _isListening = true;
      _showFeedback = false;
    });

    _speech.listen(
      localeId: 'en_US',
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        if (!mounted) return;

        _spokenText = result.recognizedWords.toLowerCase().trim();

        if (result.finalResult) {
          _speech.stop();

          if (!mounted) return;
          setState(() => _isListening = false);

          if (_spokenText.isEmpty) {
            _handleNotDetected();
          } else {
            _checkPronunciation(_spokenText);
          }
        }
      },
    );
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  void _handleNotDetected() async {
    _notDetectedAttempts++;
    debugPrint("❌ Not detected attempt: $_notDetectedAttempts");

    setState(() {
      _showFeedback = true;
      _correctFeedback = false;
    });

    await Future.delayed(const Duration(seconds: 1));
    setState(() => _showFeedback = false);

    if (_notDetectedAttempts >= 2) {
      debugPrint("💡 Showing audio tip");
      _showAudioTip();
    }
  }
  void _showAudioTip() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("We couldn't hear you 🎤"),
        content: const Text(
          "Try speaking louder and clearly.\n\nYou can also try saying:\n\"a gift\" instead of just \"gift\".",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  // ⭐ Ultra Easy Check (50%)
  void _checkPronunciation(String spoken) {
    if (_lessonData == null) return;
    final target =
    _lessonData!['questions'][_currentIndex]['word'].toLowerCase();
    final phoneme = widget.lessonLetter.toLowerCase();
    bool correct = false;

    // 1️⃣ Target word exists
    if (spoken.contains(target)) {
      correct = true;
      _matchedBy = 'Target word';
      _similarityScore = 1.0;
    }
    // 2️⃣ Phoneme exists directly (ULTRA EASY)
    else if (spoken.contains(phoneme)) {
      correct = true;
      _matchedBy = 'Phoneme match';
      _similarityScore = 0.6;
    }
    // 3️⃣ Fuzzy phoneme variants (≥ 50%)
    else if (_phonicsMap.containsKey(phoneme)) {
      for (final variant in _phonicsMap[phoneme]!) {
        final score =
        StringSimilarity.compareTwoStrings(spoken, variant);
        if (score >= 0.5) {
          correct = true;
          _matchedBy = 'Similarity (${variant})';
          _similarityScore = score;
          break;
        }
      }
    }
    correct ? _handleCorrect() : _handleWrong();
  }
  bool _isShortWord(String word) {
    return word.length <= 4; // simple heuristic for early phonics
  }

  void _handleCorrect() async {
    setState(() {
      _showFeedback = true;
      _correctFeedback = true;
      _wrongAttempts = 0;
      _notDetectedAttempts = 0;
      debugPrint("✅ Correct! Counters reset.");
    });

    await Future.delayed(const Duration(seconds: 1));

    final isLast =
        _currentIndex == _lessonData!['questions'].length - 1;

    setState(() {
      _showFeedback = false;
      _wrongAttempts = 0;
      if (!isLast) {
        _currentIndex++;
        _progress =
            (_currentIndex / _lessonData!['questions'].length) * 100;
      } else {
        _progress = 100;
        _isCompleted = true;
      }
    });

    _saveProgress();
    if (isLast) _showResult();
  }

  void _handleWrong() async {
    _wrongAttempts++;

    setState(() {
      _showFeedback = true;
      _correctFeedback = false;
    });

    await Future.delayed(const Duration(seconds: 1));
    setState(() => _showFeedback = false);

    // 💡 Show tip after 2 wrong attempts on short word
    final currentWord =
    _lessonData!['questions'][_currentIndex]['word'];

    if (_wrongAttempts >= 2 && _isShortWord(currentWord)) {
      _showPronunciationTip();
    }
  }


  void _showPronunciationTip() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Tip 💡"),
        content: const Text(
          "Try saying the word with 'a' or 'the' before it.\n\nExample:\n\"a gift\" instead of just \"gift\".",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }


  Future<void> _saveProgress() async {
    if (_childID == null || _lessonID == null) return;

    final docRef =
    _firestore.collection('PROGRESS').doc('${_childID}_$_lessonID');

    try {
      final snapshot = await docRef.get();

      double previousProgress = 0.0;
      bool wasCompleted = false;

      if (snapshot.exists) {
        previousProgress =
            (snapshot.data()?['progressPercent'] ?? 0).toDouble();
        wasCompleted = snapshot.data()?['isCompleted'] ?? false;
      }

      // 🛑 Do NOT overwrite better or completed progress
      if (wasCompleted && !_isCompleted) {
        return;
      }

      if (previousProgress >= _progress) {
        return;
      }

      await docRef.set({
        'progressPercent': _progress,
        'isCompleted': wasCompleted || _isCompleted,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore Error: $e');
    }
  }


  void _showResult() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Great Job 🎉'),
        content: const Text('You finished this speaking lesson!'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Back'),
          )
        ],
      ),
    );
  }

  Widget _feedbackOverlay() {
    if (!_showFeedback) return const SizedBox.shrink();
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Icon(
        _correctFeedback ? Icons.check_circle : Icons.cancel,
        size: 120,
        color: _correctFeedback ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_lessonData == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final q = _lessonData!['questions'][_currentIndex];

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
                LinearProgressIndicator(value: _progress / 100),
                const SizedBox(height: 20),
                Image.asset(q['image'], height: 160),
                const SizedBox(height: 20),
                Text(q['word'],
                    style:
                    const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  onPressed: _isListening ? null : _startLesson,
                  icon: const Icon(Icons.mic),
                  label:
                  Text(_isListening ? 'Listening...' : 'Hear & Speak'),
                ),
                const SizedBox(height: 20),

                // 🔍 Debug Info
                if (_spokenText.isNotEmpty) ...[
                  //Text('You said: $_spokenText'),
                  Text(
                    'Similarity: ${( _similarityScore * 100 ).toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Text(
                    'Matched by: $_matchedBy',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
          _feedbackOverlay(),
        ],
      ),
    );
  }
}

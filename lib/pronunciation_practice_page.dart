import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'services/api_client.dart';

class PronunciationPracticePage extends StatefulWidget {
  final Map<String, dynamic> lesson;

  const PronunciationPracticePage({super.key, required this.lesson});

  @override
  State<PronunciationPracticePage> createState() =>
      _PronunciationPracticePageState();
}

class _PronunciationPracticePageState extends State<PronunciationPracticePage>
    with TickerProviderStateMixin {
  bool _isRecording = false;
  int? _score;
  String _transcript = '';
  String? _speechError;
  bool _speechAvailable = false;
  String _mode = 'single'; // 'single' or 'full'

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  late AnimationController _waveController;
  late AnimationController _scoreController;
  late Animation<double> _scoreAnimation;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _scoreController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _scoreAnimation = Tween<double>(begin: 0, end: 0).animate(_scoreController);
    _initializeSpeech();
    _tts.setLanguage('zh-CN');
    _tts.setSpeechRate(0.42);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _scoreController.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  Future<void> _initializeSpeech() async {
    final available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isRecording = false);
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _isRecording = false;
          _speechError = error.errorMsg == 'error_permission'
              ? 'Bạn chưa cấp quyền micro.'
              : 'Không thể nhận dạng giọng nói. Hãy thử lại.';
        });
      },
    );
    if (mounted) setState(() => _speechAvailable = available);
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _speech.stop();
      if (mounted) setState(() => _isRecording = false);
      return;
    }

    if (!_speechAvailable) await _initializeSpeech();
    if (!_speechAvailable) {
      if (mounted) {
        setState(
          () => _speechError =
              'Thiết bị hoặc trình duyệt chưa hỗ trợ nhận dạng giọng nói.',
        );
      }
      return;
    }

    setState(() {
      _isRecording = true;
      _score = null;
      _transcript = '';
      _speechError = null;
      _scoreAnimation = Tween<double>(
        begin: 0,
        end: 0,
      ).animate(_scoreController);
    });
    _scoreController.reset();

    await _speech.listen(
      localeId: 'zh_CN',
      listenMode: stt.ListenMode.confirmation,
      onResult: (result) {
        if (!mounted) return;
        setState(() => _transcript = result.recognizedWords);
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          _finishRecording(result.recognizedWords);
        }
      },
    );
  }

  Future<void> _finishRecording(String transcript) async {
    final target = (widget.lesson['chinese'] ?? '').toString();
    final score = _calculateScore(target, transcript);
    setState(() {
      _isRecording = false;
      _transcript = transcript;
      _score = score;
      _scoreAnimation = Tween<double>(begin: 0, end: score / 100).animate(
        CurvedAnimation(parent: _scoreController, curve: Curves.easeOutCubic),
      );
    });
    _scoreController.forward(from: 0);

    try {
      await ApiClient.request(
        '/stats/pronunciation-score',
        method: 'POST',
        auth: true,
        body: {'score': score.toDouble()},
      );
    } catch (e) {
      debugPrint('Error logging pronunciation score: $e');
    }
  }

  int _calculateScore(String target, String input) {
    final valid = RegExp(r'[\w\u4e00-\u9fff]');
    final targetChars = target
        .toLowerCase()
        .split('')
        .where(valid.hasMatch)
        .toList();
    final inputChars = input
        .toLowerCase()
        .split('')
        .where(valid.hasMatch)
        .toList();
    if (targetChars.isEmpty || inputChars.isEmpty) return 0;

    final remaining = List<String>.from(inputChars);
    var matches = 0;
    for (final char in targetChars) {
      final index = remaining.indexOf(char);
      if (index >= 0) {
        matches++;
        remaining.removeAt(index);
      }
    }
    return ((matches / targetChars.length) * 100).round().clamp(0, 100);
  }

  Future<void> _playSample() async {
    await _tts.stop();
    await _tts.speak((widget.lesson['chinese'] ?? '').toString());
  }

  void _nextSentence() {
    // For single sentence lessons (mock data), there is no next sentence, but if there were:
    setState(() {
      _score = null;
      _transcript = '';
      _speechError = null;
      _scoreAnimation = Tween<double>(
        begin: 0,
        end: 0,
      ).animate(_scoreController);
      _scoreController.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Using single sentence from the lesson map
    final sentenceChinese = widget.lesson['chinese'];
    final sentencePinyin = widget.lesson['pinyin'];
    final sentenceVietnamese = widget.lesson['vietnamese'];
    final category = widget.lesson['isChallenge'] == true
        ? 'THỬ THÁCH'
        : 'HỘI THOẠI';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF32A0F4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                category,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.lesson['title'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.language_rounded, color: Color(0xFF94A3B8)),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF94A3B8),
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Dialogue Display
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: const Color(0xFFEBF5FF),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    sentencePinyin,
                    style: const TextStyle(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    sentenceChinese,
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    sentenceVietnamese,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Mode & Score Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: const Color(0xFFF1F5F9), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Mode Switcher
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _mode = 'single'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _mode == 'single'
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _mode == 'single'
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.05,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'TỪNG CÂU',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: _mode == 'single'
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFF94A3B8),
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _mode = 'full'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _mode == 'full'
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _mode == 'full'
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.05,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'CẢ BÀI',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: _mode == 'full'
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFF94A3B8),
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ĐIỂM PHÁT ÂM',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF94A3B8),
                              letterSpacing: 1,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                _score != null ? '$_score' : '--',
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const Text(
                                '/100',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: 1.0,
                              strokeWidth: 6,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFF1F5F9),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _scoreAnimation,
                              builder: (context, child) {
                                return CircularProgressIndicator(
                                  value: _scoreAnimation.value,
                                  strokeWidth: 6,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        Color(0xFF32A0F4),
                                      ),
                                  backgroundColor: Colors.transparent,
                                );
                              },
                            ),
                            Center(
                              child: Text(
                                _score != null
                                    ? (_score! >= 80
                                          ? 'A'
                                          : _score! >= 60
                                          ? 'B'
                                          : 'C')
                                    : '...',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Mic & Waveform Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: const Color(0xFFF1F5F9), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Waveform
                  SizedBox(
                    height: 40,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (index) {
                        return AnimatedBuilder(
                          animation: _waveController,
                          builder: (context, child) {
                            final height = _isRecording
                                ? 10 + Random().nextInt(30).toDouble()
                                : 8.0;
                            return Container(
                              width: 6,
                              height: height,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: _isRecording
                                    ? const Color(0xFF32A0F4)
                                    : const Color(
                                        0xFF32A0F4,
                                      ).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isRecording
                        ? 'Đang phân tích âm điệu của bạn...'
                        : 'Sẵn sàng ghi âm',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  if (_transcript.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Đã nghe: $_transcript',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ],
                  if (_speechError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _speechError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _playSample,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Column(
                              children: [
                                Icon(
                                  Icons.play_circle_filled_rounded,
                                  color: Color(0xFF94A3B8),
                                  size: 32,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'NGHE MẪU',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF64748B),
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: _toggleRecording,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            decoration: BoxDecoration(
                              color: _isRecording
                                  ? const Color(0xFFF43F5E)
                                  : const Color(0xFF005BAC),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (_isRecording
                                              ? const Color(0xFFF43F5E)
                                              : const Color(0xFF005BAC))
                                          .withValues(alpha: 0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  _isRecording
                                      ? Icons.mic_off_rounded
                                      : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'GHI ÂM',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _nextSentence,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 24,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFF1F5F9),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.arrow_forward_rounded,
                                color: Color(0xFF64748B),
                                size: 16,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'CÂU TIẾP THEO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF64748B),
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '1/1',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFCBD5E1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _score = null;
                              _scoreAnimation = Tween<double>(
                                begin: 0,
                                end: 0,
                              ).animate(_scoreController);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              border: Border.all(
                                color: const Color(0xFFF1F5F9),
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.refresh_rounded,
                                  color: Color(0xFF94A3B8),
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'THỬ LẠI',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF94A3B8),
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 24,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          border: Border.all(
                            color: const Color(0xFFF1F5F9),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.favorite_border_rounded,
                          color: Color(0xFFCBD5E1),
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'practice_history_page.dart';
import 'services/practice_api.dart';

// Custom Painter for a premium Radar Chart of AI stats
class RadarChartPainter extends CustomPainter {
  final Map<String, double> stats; // Keys: category name, Values: 0.0 to 1.0

  RadarChartPainter(this.stats);

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    final double centerY = size.height / 2;
    final double radius = math.min(centerX, centerY) * 0.85;

    final categories = stats.keys.toList();
    final int numPoints = categories.length;
    if (numPoints == 0) return;

    final Paint gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final Paint linePaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final Paint dataPaint = Paint()
      ..color = const Color(0xFF6366F1).withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    final Paint dataBorderPaint = Paint()
      ..color = const Color(0xFF6366F1)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // 1. Draw web grid levels (3 circular/polygonal concentric rings)
    for (int level = 1; level <= 3; level++) {
      final double levelRadius = radius * (level / 3.0);
      final Path gridPath = Path();
      for (int i = 0; i < numPoints; i++) {
        final double angle = (i * 2 * math.pi / numPoints) - (math.pi / 2);
        final double x = centerX + levelRadius * math.cos(angle);
        final double y = centerY + levelRadius * math.sin(angle);
        if (i == 0) {
          gridPath.moveTo(x, y);
        } else {
          gridPath.lineTo(x, y);
        }
      }
      gridPath.close();
      canvas.drawPath(gridPath, gridPaint);
    }

    // 2. Draw axes lines and labels
    final TextPainter textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    final List<Offset> dataPoints = [];

    for (int i = 0; i < numPoints; i++) {
      final double angle = (i * 2 * math.pi / numPoints) - (math.pi / 2);
      
      // Axis line
      final double axisX = centerX + radius * math.cos(angle);
      final double axisY = centerY + radius * math.sin(angle);
      canvas.drawLine(Offset(centerX, centerY), Offset(axisX, axisY), linePaint);

      // Data point calculation
      final double val = stats[categories[i]] ?? 0.5;
      final double valRadius = radius * val;
      final double dataX = centerX + valRadius * math.cos(angle);
      final double dataY = centerY + valRadius * math.sin(angle);
      dataPoints.add(Offset(dataX, dataY));

      // Draw text label at the tip
      final String label = categories[i];
      textPainter.text = TextSpan(
        text: label,
        style: const TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold),
      );
      textPainter.layout();

      // Position calculations for text
      final double labelX = centerX + (radius + 15) * math.cos(angle) - (textPainter.width / 2);
      final double labelY = centerY + (radius + 10) * math.sin(angle) - (textPainter.height / 2);
      textPainter.paint(canvas, Offset(labelX, labelY));
    }

    // 3. Draw filled data polygon
    final Path dataPath = Path();
    if (dataPoints.isNotEmpty) {
      dataPath.moveTo(dataPoints[0].dx, dataPoints[0].dy);
      for (int i = 1; i < dataPoints.length; i++) {
        dataPath.lineTo(dataPoints[i].dx, dataPoints[i].dy);
      }
      dataPath.close();
      canvas.drawPath(dataPath, dataPaint);
      canvas.drawPath(dataPath, dataBorderPaint);
    }

    // Draw little dots on vertices
    final Paint dotPaint = Paint()
      ..color = const Color(0xFF4F46E5)
      ..style = PaintingStyle.fill;
    for (final pt in dataPoints) {
      canvas.drawCircle(pt, 4.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant RadarChartPainter oldDelegate) => true;
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  String _currentStep = 'intro'; // 'intro' (config), 'quiz' (testing), 'result' (done)
  
  // Test configs
  int _questionCount = 5;
  String _difficulty = 'medium';
  bool _aiMixed = false;

  // Active quiz state
  int _currentIndex = 0;
  int _score = 0;
  final Set<int> _flaggedQuestions = {};
  
  // Timer state
  int _totalSeconds = 0;
  Timer? _timer;

  // Answer tracking state
  String? _selectedOption;
  bool _questionAnswered = false;

  // Detailed history of quiz results
  final List<Map<String, dynamic>> _userAnswersLog = [];

  // Question structure
  late List<Map<String, dynamic>> _activeQuestions;

  int? _sessionId;
  bool _isLoading = false;

  void _startQuiz() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final session = await PracticeApi.startQuiz(
        count: _questionCount,
        mode: _aiMixed ? 'practice' : 'quiz',
      );
      if (session != null) {
        final List<dynamic> rawQuestions = session['questions'] ?? [];
        final List<Map<String, dynamic>> mappedQuestions = [];
        for (var q in rawQuestions) {
          List<String> options = [];
          if (q['options'] != null) {
            try {
              options = List<String>.from(jsonDecode(q['options']));
            } catch (_) {}
          }
          mappedQuestions.add({
            'id': q['id'],
            'type': q['questionType'] ?? 'multiple_choice_meaning',
            'question': q['questionText'] ?? '',
            'pinyin': '',
            'options': options,
            'answer': q['correctAnswer'] ?? '',
          });
        }
        setState(() {
          _sessionId = session['id'];
          _activeQuestions = mappedQuestions;
          _currentIndex = 0;
          _score = 0;
          _flaggedQuestions.clear();
          _userAnswersLog.clear();
          _selectedOption = null;
          _questionAnswered = false;
          _currentStep = 'quiz';
        });
        _startTimer();
      }
    } catch (e) {
      debugPrint('Error starting quiz: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi bắt đầu kiểm tra: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _submitAnswer() async {
    if (_selectedOption == null) return;

    final currentQuestion = _activeQuestions[_currentIndex];
    final bool isCorrect = _selectedOption == currentQuestion['answer'];

    if (isCorrect) {
      _score++;
    }

    _userAnswersLog.add({
      'question': currentQuestion['question'],
      'pinyin': currentQuestion['pinyin'],
      'options': currentQuestion['options'],
      'correctAnswer': currentQuestion['answer'],
      'userAnswer': _selectedOption,
      'isCorrect': isCorrect,
    });

    setState(() {
      _questionAnswered = true;
    });

    if (_sessionId != null) {
      try {
        await PracticeApi.submitAnswer(
          sessionId: _sessionId!,
          questionId: currentQuestion['id'],
          userAnswer: _selectedOption!,
        );
      } catch (e) {
        debugPrint('Error submitting answer: $e');
      }
    }
  }

  void _nextQuestion() async {
    if (_currentIndex < _activeQuestions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _questionAnswered = false;
      });
    } else {
      _stopTimer();
      if (_sessionId != null) {
        setState(() {
          _isLoading = true;
        });
        try {
          await PracticeApi.finishQuiz(_sessionId!);
        } catch (e) {
          debugPrint('Error finishing quiz: $e');
        } finally {
          setState(() {
            _isLoading = false;
            _currentStep = 'result';
          });
        }
      } else {
        setState(() {
          _currentStep = 'result';
        });
      }
    }
  }

  void _toggleFlag(int index) async {
    final currentQuestion = _activeQuestions[index];
    final bool isFlaggedNow = !_flaggedQuestions.contains(index);
    setState(() {
      if (!isFlaggedNow) {
        _flaggedQuestions.remove(index);
      } else {
        _flaggedQuestions.add(index);
      }
    });
    if (_sessionId != null) {
      try {
        await PracticeApi.flagQuestion(
          sessionId: _sessionId!,
          questionId: currentQuestion['id'],
          isFlagged: isFlaggedNow,
        );
      } catch (e) {
        debugPrint('Error flagging question: $e');
      }
    }
  }

  // Timer helpers
  void _startTimer() {
    _timer?.cancel();
    _totalSeconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _currentStep == 'quiz') {
        setState(() {
          _totalSeconds++;
        });
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    switch (_currentStep) {
      case 'intro':
        return _buildIntroScreen();
      case 'quiz':
        return _buildQuizScreen();
      case 'result':
        return _buildResultScreen();
      default:
        return _buildIntroScreen();
    }
  }

  // 1. CONFIG INTRO SCREEN
  Widget _buildIntroScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      appBar: AppBar(
        title: const Text('Kiểm tra AI', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Color(0xFF1E293B)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header promotional card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.psychology_rounded, color: Colors.white, size: 36),
                  SizedBox(height: 12),
                  Text(
                    'Đánh giá năng lực bằng Trí tuệ Nhân tạo',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Hệ thống AI sẽ tự động phân tích sổ tay từ vựng của bạn để thiết kế bộ câu hỏi riêng biệt phù hợp với tiến độ ghi nhớ cá nhân.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Number of Questions selector
            const Text('SỐ LƯỢNG CÂU HỎI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [5, 10, 15].map((count) {
                final bool isSel = _questionCount == count;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: InkWell(
                      onTap: () => setState(() => _questionCount = count),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFF6366F1) : Colors.white,
                          border: Border.all(color: isSel ? const Color(0xFF6366F1) : const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '$count câu',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSel ? Colors.white : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Difficulty levels
            const Text('MỨC ĐỘ THỬ THÁCH', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildDifficultyChip('easy', 'Dễ'),
                const SizedBox(width: 8),
                _buildDifficultyChip('medium', 'Trung bình'),
                const SizedBox(width: 8),
                _buildDifficultyChip('hard', 'Khó'),
              ],
            ),
            const SizedBox(height: 24),

            // AI Adaptive Switch
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt, color: Colors.amber, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('AI Adaptive Mode', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B))),
                        SizedBox(height: 2),
                        Text('Độ khó tự động tăng/giảm dựa trên câu trả lời thực tế.', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                  Switch(
                    value: _aiMixed,
                    onChanged: (val) => setState(() => _aiMixed = val),
                    activeThumbColor: const Color(0xFF10B981),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Begin testing button
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _startQuiz,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.play_circle_fill_rounded, size: 18),
              label: Text(_isLoading ? 'ĐANG TẠO BÀI TEST...' : 'BẮT ĐẦU LÀM BÀI TEST'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(height: 16),
            
            // History button
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const PracticeHistoryPage()));
              },
              icon: const Icon(Icons.history_rounded, size: 18),
              label: const Text('LỊCH SỬ BÀI THI'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF4F46E5),
                side: const BorderSide(color: Color(0xFF4F46E5), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyChip(String id, String label) {
    final bool isSel = _difficulty == id;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
      selected: isSel,
      onSelected: (selected) {
        if (selected) setState(() => _difficulty = id);
      },
      selectedColor: const Color(0xFFEEF2FF),
      labelStyle: TextStyle(color: isSel ? const Color(0xFF4F46E5) : const Color(0xFF475569)),
      backgroundColor: Colors.white,
    );
  }

  // 2. ACTIVE QUIZ TESTING SCREEN
  Widget _buildQuizScreen() {
    final currentQuestion = _activeQuestions[_currentIndex];
    final bool isFlagged = _flaggedQuestions.contains(_currentIndex);
    final List options = currentQuestion['options'];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Bài Kiểm Tra AI', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            _stopTimer();
            setState(() => _currentStep = 'intro');
          },
        ),
        actions: [
          // Flag toggle
          IconButton(
            icon: Icon(isFlagged ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: isFlagged ? Colors.amber : const Color(0xFF64748B)),
            onPressed: () => _toggleFlag(_currentIndex),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress details bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Câu ${_currentIndex + 1} của ${_activeQuestions.length}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    const Icon(Icons.timer_rounded, size: 14, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Text(
                      '${_totalSeconds}s',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Progress indicator bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_currentIndex + 1) / _activeQuestions.length,
                minHeight: 6,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF6366F1)),
              ),
            ),
            const SizedBox(height: 24),

            // Question Display Container card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.01),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (currentQuestion['pinyin']!.isNotEmpty) ...[
                      Center(
                        child: Text(
                          currentQuestion['pinyin'],
                          style: const TextStyle(fontSize: 16, color: Color(0xFF6366F1), fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Center(
                      child: Text(
                        currentQuestion['question'],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Divider(height: 16),
                    const SizedBox(height: 16),

                    // Multi choice items list
                    ...options.map((opt) {
                      final bool isCorrectOpt = opt == currentQuestion['answer'];
                      final bool isSelected = _selectedOption == opt;

                      Color cardColor = Colors.white;
                      Color borderColor = const Color(0xFFE2E8F0);
                      Color textColor = const Color(0xFF1E293B);

                      if (_questionAnswered) {
                        if (isCorrectOpt) {
                          cardColor = const Color(0xFFD1FAE5);
                          borderColor = const Color(0xFF10B981);
                          textColor = const Color(0xFF065F46);
                        } else if (isSelected) {
                          cardColor = const Color(0xFFFEE2E2);
                          borderColor = const Color(0xFFEF4444);
                          textColor = const Color(0xFF991B1B);
                        }
                      } else if (isSelected) {
                        cardColor = const Color(0xFFEEF2FF);
                        borderColor = const Color(0xFF6366F1);
                        textColor = const Color(0xFF4F46E5);
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: InkWell(
                          onTap: _questionAnswered
                              ? null
                              : () {
                                  setState(() {
                                    _selectedOption = opt;
                                  });
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: cardColor,
                              border: Border.all(color: borderColor, width: isSelected || (_questionAnswered && isCorrectOpt) ? 2 : 1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    opt,
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor),
                                  ),
                                ),
                                if (_questionAnswered && isCorrectOpt)
                                  const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 16)
                                else if (_questionAnswered && isSelected && !isCorrectOpt)
                                  const Icon(Icons.cancel_rounded, color: Color(0xFFEF4444), size: 16),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Footer Submit Action button
            if (!_questionAnswered)
              ElevatedButton(
                onPressed: _selectedOption == null ? null : _submitAnswer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Gửi câu trả lời', style: TextStyle(fontWeight: FontWeight.bold)),
              )
            else
              ElevatedButton(
                onPressed: _nextQuestion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E293B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Tiếp tục', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // 3. DONE RESULTS SUMMARY SCREEN
  Widget _buildResultScreen() {
    final double accuracy = (_score / _activeQuestions.length) * 100;

    // Data metrics for Radar chart
    final Map<String, double> radarData = {
      'Từ vựng': math.min(_score / _questionCount + 0.1, 1.0),
      'Pinyin': math.min((_score / _questionCount) * 1.1, 1.0),
      'Đọc hiểu': math.min((_score / _questionCount) * 0.9, 1.0),
      'Phản xạ': math.max(1.0 - (_totalSeconds / 100), 0.2),
      'Ngữ pháp': math.min((_score / _questionCount) * 0.8, 1.0),
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Kết Quả Kiểm Tra', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Score Trophy Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 8),
                  const Text(
                    'Hoàn thành bài kiểm tra AI!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMetricItem('Điểm Số', '$_score / ${_activeQuestions.length}', const Color(0xFF4F46E5)),
                      _buildMetricItem('Độ chính xác', '${accuracy.toInt()}%', const Color(0xFF10B981)),
                      _buildMetricItem('Thời gian', '${_totalSeconds}s', const Color(0xFFD97706)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Radar Chart Section
            const Text(
              'BIỂU ĐỒ NĂNG LỰC NHẬN THỨC',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5),
            ),
            const SizedBox(height: 12),
            Container(
              height: 220,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: CustomPaint(
                painter: RadarChartPainter(radarData),
                child: Container(),
              ),
            ),
            const SizedBox(height: 24),

            // Detailed answers review
            const Text(
              'CHI TIẾT ĐÁP ÁN BÀI LÀM',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5),
            ),
            const SizedBox(height: 12),

            ..._userAnswersLog.map((logItem) {
              final bool isCorrect = logItem['isCorrect'] as bool;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isCorrect ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                          color: isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            logItem['question'],
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Câu trả lời của bạn: ${logItem['userAnswer']}',
                      style: TextStyle(fontSize: 12, color: isCorrect ? const Color(0xFF065F46) : const Color(0xFF991B1B)),
                    ),
                    if (!isCorrect)
                      Text(
                        'Đáp án đúng: ${logItem['correctAnswer']}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF065F46), fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 24),

            // Final restart actions buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _currentStep = 'intro';
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF6366F1),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Làm bài test mới', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _currentStep = 'intro';
                      });
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Về màn hình chính', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 8, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
        ),
      ],
    );
  }
}

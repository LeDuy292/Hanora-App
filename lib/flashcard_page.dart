import 'dart:math';
import 'package:flutter/material.dart';
import 'services/flashcard_api.dart';
import 'create_flashcard_page.dart';

class FlashcardPage extends StatefulWidget {
  const FlashcardPage({super.key});

  @override
  State<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends State<FlashcardPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isFront = true;
  bool _isLoading = true;
  bool _isFinished = false;
  
  List<dynamic> _reviewCards = [];
  int _currentIndex = 0;
  DateTime? _cardStartTime;
  int _knowCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
    _loadCards();
  }

  Future<void> _loadCards() async {
    setState(() { _isLoading = true; });
    try {
      final cards = await FlashcardApi.getReviewCards();
      if (mounted) {
        setState(() {
          _reviewCards = cards ?? [];
          _isLoading = false;
          _cardStartTime = DateTime.now();
        });
      }
    } catch (e) {
      debugPrint('Error loading cards: $e');
      if (mounted) {
        setState(() {
          _reviewCards = [];
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_isFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    setState(() {
      _isFront = !_isFront;
    });
  }

  void _submitReview(int result) async {
    if (_currentIndex >= _reviewCards.length) return;
    final card = _reviewCards[_currentIndex];
    final responseMs = _cardStartTime != null ? DateTime.now().difference(_cardStartTime!).inMilliseconds : 0;
    
    if (result == 0) _knowCount++;

    // Tối ưu UI: chuyển qua thẻ kế luôn
    setState(() {
      _isFront = true;
      _controller.value = 0; // reset lật thẻ
      _currentIndex++;
      _cardStartTime = DateTime.now();
      if (_currentIndex >= _reviewCards.length) {
        _isFinished = true;
        _completeSession();
      }
    });

    // Gọi API ngầm
    await FlashcardApi.submitReview(card['id'], result, responseMs);
  }

  void _completeSession() {
    FlashcardApi.completeSession(
      cardsStudied: _reviewCards.length,
      knowCount: _knowCount,
      completedDeck: true,
      completedWithoutInterruption: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Ôn tập Flashcard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Settings
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateFlashcardPage()),
          );
          if (result == true) {
            _loadCards(); // Load lại danh sách thẻ nếu tạo mới thành công
          }
        },
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tạo thẻ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
    }
    
    if (_reviewCards.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              "Chưa có thẻ nào cần ôn lúc này! 🎉",
              style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Hãy thêm từ vựng mới hoặc quay lại sau nhé.",
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    if (_isFinished || _currentIndex >= _reviewCards.length) {
      return _buildFinishScreen();
    }

    return Column(
      children: [
            // Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (_currentIndex + 1) / _reviewCards.length,
                        backgroundColor: Colors.grey.shade300,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text('${_currentIndex + 1} / ${_reviewCards.length}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                ],
              ),
            ),
            
            // Flashcard Area
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: _flipCard,
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: AnimatedBuilder(
                      animation: _animation,
                      builder: (context, child) {
                        final angle = _animation.value * pi;
                        final isUnder = angle > pi / 2;

                        return Transform(
                          transform: Matrix4.rotationY(angle),
                          alignment: Alignment.center,
                          child: isUnder
                              ? Transform(
                                  transform: Matrix4.rotationY(pi),
                                  alignment: Alignment.center,
                                  child: _buildBackCard(),
                                )
                              : _buildFrontCard(),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            // Controls
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: _isFront
                  ? ElevatedButton(
                      onPressed: _flipCard,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        minimumSize: const Size(double.infinity, 60),
                      ),
                      child: const Text('Hiện đáp án', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildActionButton(Icons.close, Colors.red, 'Quên', () => _submitReview(1)),
                        _buildActionButton(Icons.warning_amber_rounded, Colors.orange, 'Khó', () => _submitReview(1)),
                        _buildActionButton(Icons.check, Colors.green, 'Nhớ', () => _submitReview(0)),
                      ],
                    ),
            )
          ],
        );
  }

  Widget _buildFrontCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 400),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _reviewCards[_currentIndex]['word'] ?? '',
              style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, fontFamily: 'Noto Sans SC'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              '[ ${_reviewCards[_currentIndex]['pinyin'] ?? ''} ]',
              style: const TextStyle(fontSize: 24, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 40),
            const Text(
              'Chạm để lật',
              style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 400),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _reviewCards[_currentIndex]['translation'] ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, color: Colors.black87),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinishScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.green, size: 80),
          const SizedBox(height: 24),
          const Text(
            "Hoàn thành ôn tập!",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "Bạn đã ôn $_knowCount/${_reviewCards.length} từ thành công.",
            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Trở về', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, String label, VoidCallback onPressed) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(16),
            backgroundColor: color.withOpacity(0.1),
            foregroundColor: color,
            elevation: 0,
          ),
          child: Icon(icon, size: 32),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

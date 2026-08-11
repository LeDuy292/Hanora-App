import 'package:flutter/material.dart';
import 'pronunciation_practice_page.dart';

class PronunciationPage extends StatefulWidget {
  const PronunciationPage({super.key});

  @override
  State<PronunciationPage> createState() => _PronunciationPageState();
}

class _PronunciationPageState extends State<PronunciationPage> {
  String _searchQuery = '';
  
  final List<Map<String, dynamic>> _samples = [
    {
      'id': 'hsk1-01',
      'title': 'Đi siêu thị',
      'level': 'HSK 1',
      'duration': '2m',
      'chinese': '你好，这个苹果多少钱一斤？',
      'pinyin': 'Nǐ hǎo, zhè ge píngguǒ duōshǎo qián yī jīn?',
      'vietnamese': 'Chào bạn, táo này bao nhiêu tiền một cân?',
      'isChallenge': false,
    },
    {
      'id': 'hsk3-01',
      'title': 'Học tập tại Bắc Kinh',
      'level': 'HSK 3',
      'duration': '45s',
      'chinese': '我想在北京学习。',
      'pinyin': 'Wǒ xiǎng zài Běijīng xuéxí.',
      'vietnamese': 'Tôi muốn học tập tại Bắc Kinh.',
      'isChallenge': false,
    },
    {
      'id': 'hsk4-challenge',
      'title': 'Thử thách HSK 4',
      'level': 'HSK 4',
      'duration': '1m 30s',
      'chinese': '遇到困难时，我们不能轻易放弃，必须坚持到底。',
      'pinyin': 'Yù dào kùnnán shí, wǒmen bùnéng qīngyì fàngqì, bìxū jiānchí dàodǐ.',
      'vietnamese': 'Khi gặp khó khăn, chúng ta không thể dễ dàng bỏ cuộc, phải kiên trì đến cùng.',
      'isChallenge': true,
    },
  ];

  void _showComingSoon() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: const Icon(Icons.construction_rounded, color: Color(0xFF3B82F6), size: 32),
              ),
              const SizedBox(height: 20),
              const Text(
                'Đang Phát Triển',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tính năng luyện phát âm AI đang được đội ngũ hoàn thiện. Vui lòng quay lại trải nghiệm sau nhé!',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 14, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Đã hiểu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredSamples = _samples.where((s) {
      final query = _searchQuery.toLowerCase();
      return s['title']!.toLowerCase().contains(query) || s['chinese']!.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Section
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF2088E2),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF2088E2).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LUYỆN NÓI TIẾNG TRUNG AI',
                    style: TextStyle(
                      color: Color(0xFFDBEAFE),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Luyện Phát Âm\nChuẩn AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Cải thiện ngữ điệu và độ chính xác của bạn với hệ thống phân tích giọng nói thông minh.',
                    style: TextStyle(
                      color: Color(0xFFEFF6FF),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _showComingSoon,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 20, color: Color(0xFF60A5FA)),
                    label: const Text('Tự thêm bài luyện tập'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF011C3A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Quick Stats Grid
            Row(
              children: [
                Expanded(child: _buildStatCard('ĐIỂM TB', '85', '/ 100', Icons.workspace_premium_rounded, Colors.blue)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('LƯỢT THỬ', '12', 'lượt', Icons.mic_rounded, Colors.indigo)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildStatCard('HỌC HÔM NAY', '45', 'phút', Icons.schedule_rounded, Colors.teal)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('XU HƯỚNG', 'Rất', 'tốt', Icons.trending_up_rounded, Colors.orange)),
              ],
            ),
            const SizedBox(height: 32),

            // Header & Search
            const Text(
              'Danh sách Văn mẫu Có sẵn',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 16),
            TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Tìm kiếm văn mẫu...',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Lessons List
            ...filteredSamples.map((lesson) {
              if (lesson['isChallenge'] == true) {
                return _buildChallengeCard(lesson);
              }
              return _buildLessonCard(lesson);
            }),

            // Add Custom Content Button
            GestureDetector(
              onTap: _showComingSoon,
              child: Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.5),
                  border: Border.all(color: const Color(0xFFE2E8F0), width: 2, style: BorderStyle.solid), // In Flutter, dashed is hard, so we use solid but style it lightly
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                      child: const Icon(Icons.add_rounded, color: Color(0xFF94A3B8), size: 28),
                    ),
                    const SizedBox(height: 16),
                    const Text('Thêm nội dung riêng', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF334155), fontSize: 16)),
                    const SizedBox(height: 4),
                    const Text('DÁN VĂN BẢN BẤT KỲ ĐỂ LUYỆN TẬP', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 1)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value1, String value2, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color[600], size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 0.5)),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(text: value1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                      TextSpan(text: ' $value2', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonCard(Map<String, dynamic> lesson) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: lesson['level'] == 'HSK 1' ? const Color(0xFFEFF6FF) : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson['level'],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: lesson['level'] == 'HSK 1' ? const Color(0xFF1D4ED8) : const Color(0xFF4338CA),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 14, color: Color(0xFF94A3B8)),
                  const SizedBox(width: 4),
                  Text(lesson['duration'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(lesson['chinese'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          const SizedBox(height: 4),
          Text(lesson['pinyin'], style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Color(0xFF94A3B8))),
          const SizedBox(height: 8),
          Text('"${lesson['vietnamese']}"', style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => PronunciationPracticePage(lesson: lesson)),
                );
              },
              icon: const Icon(Icons.record_voice_over_rounded, size: 18),
              label: const Text('Luyện tập ngay', style: TextStyle(fontWeight: FontWeight.w900)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF8FAFC),
                foregroundColor: const Color(0xFF2563EB),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChallengeCard(Map<String, dynamic> challenge) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFF8FAFC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4E6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${challenge['level']} - THỬ THÁCH',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFBE123C), letterSpacing: 0.5),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.wb_sunny_rounded, size: 14, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 4),
                    const Text('Bonus Point', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                  ],
                ),
                const SizedBox(height: 16),
                Text(challenge['chinese'], style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                const SizedBox(height: 4),
                Text(challenge['pinyin'], style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Color(0xFF94A3B8))),
                const SizedBox(height: 12),
                Text('"${challenge['vietnamese']}"', style: const TextStyle(fontSize: 15, color: Color(0xFF64748B), height: 1.5)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => PronunciationPracticePage(lesson: challenge)),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF005BAC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('Bắt đầu thử thách', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

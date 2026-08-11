import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:google_sign_in_web/google_sign_in_web.dart' as web;
import 'services/auth_api.dart';
import 'main_navigation_screen.dart';

void main() {
  runApp(const HanoraApp());
}

class HanoraApp extends StatelessWidget {
  const HanoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hanora - Học Tiếng Trung Thông Qua Văn Bản',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF004AC6),
          primary: const Color(0xFF004AC6),
          secondary: const Color(0xFF006C4A),
          surface: const Color(0xFFFAF8FF),
        ),
        fontFamily: 'Inter',
      ),
      home: const LandingPage(),
    );
  }
}

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _submitConsultation() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Đăng ký tư vấn thành công! Chúng tôi sẽ liên hệ sớm nhất.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF006C4A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      _phoneController.clear();
    }
  }

  void _showNotification(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToLogin({bool isLogin = true}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoginPage(initialIsLogin: isLogin),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWide = screenWidth >= 768;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8FF).withValues(alpha: 0.8),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            const Icon(
              Icons.language,
              color: Color(0xFF004AC6),
              size: 28,
            ),
            const SizedBox(width: 8),
            const Text(
              'Hanora',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Color(0xFF004AC6),
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton(
              onPressed: () => _navigateToLogin(isLogin: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Bắt đầu',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeroSection(isWide),
            _buildFeaturesSection(isWide),
            _buildPricingSection(isWide),
            _buildFeedbackSection(isWide),
            _buildConsultationSection(isWide),
            _buildFooterSection(isWide),
          ],
        ),
      ),
    );
  }

  // 1. Hero Section
  Widget _buildHeroSection(bool isWide) {
    if (isWide) {
      return Container(
        height: 520,
        color: const Color(0xFF0F172A),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 32.0),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Học Tiếng Trung\nThông Qua Văn Bản',
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.2,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Đọc tài liệu, tra từ, ôn tập - tất cả trong một nền tảng. Nâng cao trình độ tiếng Trung của bạn ngay hôm nay.',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[300],
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 36),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: () => _navigateToLogin(isLogin: false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF2563EB),
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Bắt đầu miễn phí',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        OutlinedButton(
                          onPressed: () => _showNotification('Đang mở video demo...'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white, width: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Xem demo',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.play_circle_fill, size: 18),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48),
              Expanded(
                flex: 4,
                child: Container(
                  height: 380,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                    image: const DecorationImage(
                      image: NetworkImage(
                        'https://lh3.googleusercontent.com/aida-public/AB6AXuCkrzXly4W68wYQ7STCB_zhnQPxss3PR4-xwWL701BpGOr00vXttngR-trkOkcQm1X3mlN0yzTRYvh3A6-EtzU3E7ilL7oz0GFCN8eLPHSMqnz2J-jKO_6hE28oCh5Q5zER_Ds5N4QdNytH5s_KixEyjWeMAS18ubLT8ZUsHZMHTp7GG24XpW54cFqbKEco9B3Ehc9MtwEzCtpOwAuOFMzevTBlL1sgUaJ1c6azvhWHMhQ2wYHe9Nk',
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      return Stack(
        children: [
          // Background Image Container
          Container(
            height: 520,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: NetworkImage(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuCkrzXly4W68wYQ7STCB_zhnQPxss3PR4-xwWL701BpGOr00vXttngR-trkOkcQm1X3mlN0yzTRYvh3A6-EtzU3E7ilL7oz0GFCN8eLPHSMqnz2J-jKO_6hE28oCh5Q5zER_Ds5N4QdNytH5s_KixEyjWeMAS18ubLT8ZUsHZMHTp7GG24XpW54cFqbKEco9B3Ehc9MtwEzCtpOwAuOFMzevTBlL1sgUaJ1c6azvhWHMhQ2wYHe9Nk',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Dark Overlay with Gradient
          Container(
            height: 520,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.3),
                  Colors.black.withValues(alpha: 0.6),
                  const Color(0xFF131B2E).withValues(alpha: 0.95),
                ],
              ),
            ),
          ),
          // Content
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Học Tiếng Trung\nThông Qua Văn Bản',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.2,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Đọc tài liệu, tra từ, ôn tập - tất cả trong một nền tảng. Nâng cao trình độ tiếng Trung của bạn ngay hôm nay.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[300],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: () => _navigateToLogin(isLogin: false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF2563EB),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Text(
                          'Bắt đầu miễn phí',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _showNotification('Đang mở video demo...'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 2),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Text(
                          'Xem demo',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.play_circle_fill, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      );
    }
  }

  // 2. Features Section
  Widget _buildFeaturesSection(bool isWide) {
    return Container(
      color: const Color(0xFFFAF8FF),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 48 : 24,
        vertical: 64,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tính Năng Nổi Bật',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Color(0xFF131B2E),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 48),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildFeatureCard(
                    icon: Icons.menu_book_rounded,
                    iconColor: const Color(0xFF2563EB),
                    bgColor: const Color(0xFFEEF2FF),
                    title: 'Smart PDF Reader',
                    description: 'OCR tự động, tra từ bằng cách bấm, lưu annotation.',
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _buildFeatureCard(
                    icon: Icons.psychology,
                    iconColor: Colors.indigo[600]!,
                    bgColor: Colors.indigo[50]!,
                    title: 'AI Flashcards',
                    description: 'SRS lặp lại ngắt quãng, tự động tạo từ văn bản.',
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _buildFeatureCard(
                    icon: Icons.mic,
                    iconColor: const Color(0xFF10B981),
                    bgColor: const Color(0xFFECFDF5),
                    title: 'AI Pronunciation',
                    description: 'Chấm điểm phát âm, feedback chi tiết từng ký tự.',
                  ),
                ),
              ],
            )
          else
            Column(
              children: [
                _buildFeatureCard(
                  icon: Icons.menu_book_rounded,
                  iconColor: const Color(0xFF2563EB),
                  bgColor: const Color(0xFFEEF2FF),
                  title: 'Smart PDF Reader',
                  description: 'OCR tự động, tra từ bằng cách bấm, lưu annotation.',
                ),
                const SizedBox(height: 16),
                _buildFeatureCard(
                  icon: Icons.psychology,
                  iconColor: Colors.indigo[600]!,
                  bgColor: Colors.indigo[50]!,
                  title: 'AI Flashcards',
                  description: 'SRS lặp lại ngắt quãng, tự động tạo từ văn bản.',
                ),
                const SizedBox(height: 16),
                _buildFeatureCard(
                  icon: Icons.mic,
                  iconColor: const Color(0xFF10B981),
                  bgColor: const Color(0xFFECFDF5),
                  title: 'AI Pronunciation',
                  description: 'Chấm điểm phát âm, feedback chi tiết từng ký tự.',
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC3C6D7).withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF131B2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF434655),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // 3. Pricing Section
  Widget _buildPricingSection(bool isWide) {
    return Container(
      color: const Color(0xFFF2F3FF),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 48 : 24,
        vertical: 64,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Bảng Giá',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Color(0xFF131B2E),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 48),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildPricingCard(
                    title: 'Gói Cơ Bản',
                    price: 'Miễn phí',
                    isHighlighted: false,
                    features: [
                      '5 tài liệu/tháng',
                      '100 từ vựng lưu',
                    ],
                    buttonText: 'Chọn gói này',
                    onPressed: () => _navigateToLogin(isLogin: false),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _buildPricingCard(
                    title: 'Gói Tháng',
                    price: '99k/tháng',
                    isHighlighted: true,
                    badge: 'Phổ biến nhất',
                    features: [
                      'Không giới hạn tài liệu',
                      'Không giới hạn từ vựng',
                    ],
                    buttonText: 'Chọn gói này',
                    onPressed: () => _navigateToLogin(isLogin: false),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _buildPricingCard(
                    title: 'Gói Năm',
                    price: '599k/năm',
                    isHighlighted: false,
                    features: [
                      'Tất cả tính năng',
                      'Tiết kiệm 50%',
                    ],
                    buttonText: 'Chọn gói này',
                    onPressed: () => _navigateToLogin(isLogin: false),
                  ),
                ),
              ],
            )
          else
            Column(
              children: [
                _buildPricingCard(
                  title: 'Gói Cơ Bản',
                  price: 'Miễn phí',
                  isHighlighted: false,
                  features: [
                    '5 tài liệu/tháng',
                    '100 từ vựng lưu',
                  ],
                  buttonText: 'Chọn gói này',
                  onPressed: () => _navigateToLogin(isLogin: false),
                ),
                const SizedBox(height: 24),
                _buildPricingCard(
                  title: 'Gói Tháng',
                  price: '99k/tháng',
                  isHighlighted: true,
                  badge: 'Phổ biến nhất',
                  features: [
                    'Không giới hạn tài liệu',
                    'Không giới hạn từ vựng',
                  ],
                  buttonText: 'Chọn gói này',
                  onPressed: () => _navigateToLogin(isLogin: false),
                ),
                const SizedBox(height: 24),
                _buildPricingCard(
                  title: 'Gói Năm',
                  price: '599k/năm',
                  isHighlighted: false,
                  features: [
                    'Tất cả tính năng',
                    'Tiết kiệm 50%',
                  ],
                  buttonText: 'Chọn gói này',
                  onPressed: () => _navigateToLogin(isLogin: false),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPricingCard({
    required String title,
    required String price,
    required bool isHighlighted,
    String? badge,
    required List<String> features,
    required String buttonText,
    required VoidCallback onPressed,
  }) {
    final cardBgColor = isHighlighted ? const Color(0xFF2563EB) : Colors.white;
    final textColor = isHighlighted ? Colors.white : const Color(0xFF131B2E);
    final subTextColor = isHighlighted ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF434655);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isHighlighted
                  ? Colors.transparent
                  : const Color(0xFFC3C6D7).withValues(alpha: 0.4),
            ),
            boxShadow: [
              BoxShadow(
                color: isHighlighted
                    ? const Color(0xFF2563EB).withValues(alpha: 0.3)
                    : const Color(0xFF0F172A).withValues(alpha: 0.03),
                blurRadius: 20,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Column(
            children: [
              if (isHighlighted) const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                price,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: isHighlighted ? Colors.white : const Color(0xFF004AC6),
                ),
              ),
              const SizedBox(height: 20),
              const Divider(color: Color(0xFFC3C6D7), height: 1, thickness: 0.5),
              const SizedBox(height: 20),
              Column(
                children: features.map((feature) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: isHighlighted ? const Color(0xFF85F8C4) : const Color(0xFF006C4A),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            feature,
                            style: TextStyle(
                              fontSize: 15,
                              color: subTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isHighlighted ? Colors.white : Colors.transparent,
                    foregroundColor: isHighlighted ? const Color(0xFF2563EB) : const Color(0xFF2563EB),
                    elevation: isHighlighted ? 2 : 0,
                    side: isHighlighted ? BorderSide.none : const BorderSide(color: Color(0xFF2563EB), width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    buttonText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (badge != null)
          Positioned(
            top: -12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFDF9F),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: Text(
                  badge.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF261A00),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // 4. Feedback (Testimonials) Section
  Widget _buildFeedbackSection(bool isWide) {
    final testimonials = [
      _buildFeedbackCard(
        rating: 5,
        comment: '"Hanora giúp mình đọc báo tiếng Trung dễ dàng hơn rất nhiều. Tính năng tra từ siêu đỉnh!"',
        avatarUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuBmdYYXLxyyo1aKYEfYM6SLY4BOCfreqzZByGHFv7-Iw3TQgb7ChoHGd5Nc1_hPSe5PfVdjCMRzKqeccn6Tswfd7TNjJ_xdHn8MQGwrWSySMxxUREaO-is72zbfg3hoR4gpTXb_FcvfgdOkw9bKsGd2IR0RGTysVDdhDSBDM3qYv_WYsIs4vB56hnA5rY6qvk78Rb2XiW2iFi3UqgNEAB77KuiBJc23H_ZGgHPhifjWOGKNNtNA0kM',
        name: 'Nguyễn Minh Anh',
        subtitle: 'HSK 4',
      ),
      _buildFeedbackCard(
        rating: 5,
        comment: '"Phần chấm điểm phát âm rất chi tiết, mình đã cải thiện được ngữ điệu chỉ sau 1 tháng."',
        name: 'Trần Văn Tùng',
        subtitle: 'Sinh viên ngoại ngữ',
        initials: 'T',
      ),
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(
              'Nhận Xét Từ Cộng Đồng',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Color(0xFF131B2E),
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 36),
          if (isWide)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                testimonials[0],
                const SizedBox(width: 24),
                testimonials[1],
              ],
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  testimonials[0],
                  const SizedBox(width: 16),
                  testimonials[1],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard({
    required int rating,
    required String comment,
    String? avatarUrl,
    required String name,
    required String subtitle,
    String? initials,
  }) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC3C6D7).withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(rating, (index) {
              return const Icon(
                Icons.star,
                color: Color(0xFFF9BD22),
                size: 18,
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            comment,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF434655),
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (avatarUrl != null)
                CircleAvatar(
                  radius: 20,
                  backgroundImage: NetworkImage(avatarUrl),
                )
              else if (initials != null)
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFDBE1FF),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Color(0xFF004AC6),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF131B2E),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF434655),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. Consultation Section
  Widget _buildConsultationSection(bool isWide) {
    final formWidget = Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 30,
            offset: const Offset(0, 10),
          )
        ],
        border: Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.1)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Bạn vẫn còn câu hỏi thắc mắc?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF131B2E),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Đội ngũ Hanora sẽ liên hệ trực tiếp để tư vấn lộ trình học phù hợp nhất!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF434655),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'Số điện thoại của bạn',
                prefixIcon: const Icon(Icons.phone_iphone, color: Color(0xFF434655)),
                filled: true,
                fillColor: const Color(0xFFFAF8FF),
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFC3C6D7)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: const Color(0xFFC3C6D7).withValues(alpha: 0.6)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập số điện thoại';
                }
                if (value.trim().length < 9) {
                  return 'Số điện thoại không hợp lệ';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submitConsultation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Đăng ký tư vấn',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      color: const Color(0xFFFAF8FF),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 48 : 24,
        vertical: 64,
      ),
      child: isWide
          ? Center(
              child: SizedBox(
                width: 550,
                child: formWidget,
              ),
            )
          : formWidget,
    );
  }

  // 6. Footer Section
  Widget _buildFooterSection(bool isWide) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 48 : 24,
        vertical: 48,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Hanora',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF004AC6),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Nền tảng học tiếng Trung thông minh thông qua văn bản và tài liệu thực tế.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF434655),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [
              _buildFooterLink('Về chúng tôi'),
              _buildFooterLink('Tính năng'),
              _buildFooterLink('Bảng giá'),
              _buildFooterLink('Điều khoản'),
              _buildFooterLink('Liên hệ'),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(color: Color(0xFFC3C6D7), height: 1, thickness: 0.5),
          const SizedBox(height: 24),
          const Text(
            '© 2024 Hanora Chinese Learning. All rights reserved.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF434655),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterLink(String label) {
    return InkWell(
      onTap: () => _showNotification('Điều hướng đến: $label'),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF434655),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  final bool initialIsLogin;
  const LoginPage({super.key, this.initialIsLogin = true});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late bool _isLogin;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isLoadingGoogle = false;
  String? _errorMessage;
  bool _rememberMe = true;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _isLogin = widget.initialIsLogin;
    
    // Initialize GoogleSignIn safely
    _initializeGoogleSignIn();

    // Listen to Google Sign-In events (required for Web)
    GoogleSignIn.instance.authenticationEvents.listen((event) async {
      if (event is GoogleSignInAuthenticationEventSignIn) {
        if (!mounted) return;
        setState(() {
          _isLoadingGoogle = true;
          _errorMessage = null;
        });

        try {
          final idToken = event.user.authentication.idToken;
          if (idToken != null) {
            await AuthApi.googleLogin(idToken);
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => MainNavigationScreen(
                  userName: event.user.displayName ?? 'Người dùng Google',
                  onLogout: () async {
                    await GoogleSignIn.instance.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const LandingPage()),
                      (route) => false,
                    );
                  },
                ),
              ),
              (route) => false,
            );
          } else {
            throw Exception('Không nhận được thông tin xác thực từ Google.');
          }
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _errorMessage = e.toString();
            _isLoadingGoogle = false;
          });
        }
      }
    });
  }

  static bool _googleInitialized = false;

  void _initializeGoogleSignIn() {
    if (_googleInitialized) return;
    try {
      GoogleSignIn.instance.initialize(
        clientId: '220609555484-139l59hfp2il1gbbh0k88blhs9qvjtbu.apps.googleusercontent.com',
      );
      _googleInitialized = true;
    } catch (_) {
      // already initialized
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    setState(() {
      _errorMessage = null;
    });

    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final name = _nameController.text.trim();
      
      try {
        if (_isLogin) {
          await AuthApi.login(email, password);
        } else {
          await AuthApi.register(name, email, password);
        }

        if (!mounted) return;
        setState(() {
          _isLoading = false;
        });

        final String displayName = !_isLogin && name.isNotEmpty
            ? name
            : 'Người dùng Hanora';
            
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => MainNavigationScreen(
                userName: displayName,
                onLogout: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const LandingPage()),
                    (route) => false,
                  );
                },
              ),
            ),
            (route) => false,
          );
        }
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    } else {
      setState(() {
        _errorMessage = "Vui lòng điền đầy đủ và đúng định dạng các thông tin.";
      });
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() {
      _errorMessage = null;
      _isLoadingGoogle = true;
    });

    try {
      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate();

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final idToken = googleAuth.idToken;

      if (idToken != null) {
        await AuthApi.googleLogin(idToken);

        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => MainNavigationScreen(
              userName: googleUser.displayName ?? 'Người dùng Google',
              onLogout: () async {
                await GoogleSignIn.instance.signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LandingPage()),
                  (route) => false,
                );
              },
            ),
          ),
          (route) => false,
        );
      } else {
        throw Exception('Không nhận được thông tin xác thực từ Google.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoadingGoogle = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07080D),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // 1. BRANDED BACKGROUND IMAGE WITH GRADIENT OVERLAY
          Positioned.fill(
            child: Image.asset(
              'assets/backgroundLogin.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                // Fallback to a solid color gradient if the asset is missing
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF0F172A),
                        Color(0xFF07080D),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Slight overlay to dim the image and boost contrast
          Positioned.fill(
            child: Container(
              color: const Color(0xFF07080D).withValues(alpha: 0.2),
            ),
          ),

          // 2. MAIN SCROLLABLE CONTENT
          SafeArea(
            child: Column(
              children: [
                // TOP BRANDING HEADER
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back button + Brand
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 8),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Inter',
                                letterSpacing: -0.5,
                              ),
                              children: [
                                TextSpan(text: 'Hano', style: TextStyle(color: Colors.white)),
                                TextSpan(text: 'ra', style: TextStyle(color: Color(0xFF2563EB))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Language selector
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.language, color: Colors.white70, size: 14),
                            SizedBox(width: 6),
                            Text(
                              'English',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_drop_down, color: Colors.white54, size: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // CENTRAL GLASSMORPHIC CARD
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 420),
                            padding: const EdgeInsets.all(28.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDFBF7).withValues(alpha: 0.85),
                              border: Border.all(color: const Color(0xFFD6CFC7), width: 1),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 50,
                                  offset: const Offset(0, 24),
                                ),
                                BoxShadow(
                                  color: const Color(0xFFAF382B).withValues(alpha: 0.05),
                                  blurRadius: 80,
                                  offset: Offset.zero,
                                ),
                              ],
                            ),
                            child: _buildFormCardContent(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // FOOTER CREDITS
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                    child: Text(
                      '© ${DateTime.now().year} Hanora Inc. All rights reserved.',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Inside the Glassmorphic card
  Widget _buildFormCardContent() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header info
          Text(
            _isLogin ? 'Đăng nhập' : 'Đăng ký',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF5C2A25),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isLogin
                ? 'Chào mừng bạn quay trở lại Hanora'
                : 'Tạo tài khoản để bắt đầu học tập',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF7E746B),
            ),
          ),
          const SizedBox(height: 20),

          // Error box display
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFAF382B).withValues(alpha: 0.05),
                border: Border.all(color: const Color(0xFFAF382B).withValues(alpha: 0.2)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFFAF382B), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFAF382B),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Name Input field (Sign up only)
          if (!_isLogin) ...[
            _buildFieldLabel('Họ và tên'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nameController,
              cursorColor: const Color(0xFFAF382B),
              style: const TextStyle(color: Color(0xFF2D2A26), fontSize: 14),
              decoration: _buildInputDecoration(hint: 'Nhập họ và tên của bạn'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng điền họ và tên.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
          ],

          // Email Input field
          _buildFieldLabel('Email'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _emailController,
            cursorColor: const Color(0xFFAF382B),
            style: const TextStyle(color: Color(0xFF2D2A26), fontSize: 14),
            keyboardType: TextInputType.emailAddress,
            decoration: _buildInputDecoration(hint: 'Nhập địa chỉ email của bạn'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng điền địa chỉ email.';
              }
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                return 'Email không đúng định dạng.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Password Input field
          _buildFieldLabel('Mật khẩu'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            cursorColor: const Color(0xFFAF382B),
            obscureText: _obscurePassword,
            style: const TextStyle(color: Color(0xFF2D2A26), fontSize: 14),
            decoration: _buildInputDecoration(
              hint: '••••••••',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF7E746B),
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng điền mật khẩu.';
              }
              if (value.length < 6) {
                return 'Mật khẩu phải từ 6 ký tự.';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),

          // Remember Me & Forgot Password
          if (_isLogin) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _rememberMe,
                          activeColor: const Color(0xFFAF382B),
                          checkColor: Colors.white,
                          onChanged: (val) {
                            setState(() {
                              _rememberMe = val ?? true;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Ghi nhớ tôi',
                          style: TextStyle(
                            color: Color(0xFF7E746B),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => _showForgotPasswordDialog(),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Quên mật khẩu?',
                    style: TextStyle(
                      color: Color(0xFF7E746B),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ] else ...[
            const SizedBox(height: 16),
          ],

          // Submit Button
          ElevatedButton(
            onPressed: (_isLoading || _isLoadingGoogle) ? null : _submitForm,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAF382B),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFAF382B).withValues(alpha: 0.6),
              elevation: 4,
              shadowColor: const Color(0xFFAF382B).withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    _isLogin ? 'Đăng nhập' : 'Đăng ký ngay',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
          ),
          const SizedBox(height: 20),

          // Divider
          Row(
            children: const [
              Expanded(child: Divider(color: Color(0xFFD6CFC7), thickness: 0.5)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.0),
                child: Text(
                  'HOẶC',
                  style: TextStyle(
                    color: Color(0xFFA89F95),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Color(0xFFD6CFC7), thickness: 0.5)),
            ],
          ),
          const SizedBox(height: 20),

          // Google Login Section
          const Center(
            child: Text(
              'ĐĂNG NHẬP BẰNG GOOGLE',
              style: TextStyle(
                color: Color(0xFFA89F95),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: kIsWeb
              ? (GoogleSignInPlatform.instance as web.GoogleSignInPlugin).renderButton(
                  configuration: web.GSIButtonConfiguration(
                    type: web.GSIButtonType.standard,
                    shape: web.GSIButtonShape.rectangular,
                  ),
                )
              : OutlinedButton(
                  onPressed: (_isLoading || _isLoadingGoogle) ? null : _loginWithGoogle,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF2D2A26),
                    side: const BorderSide(color: Color(0xFFD6CFC7), width: 1),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoadingGoogle
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Color(0xFFAF382B),
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.network(
                              'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/480px-Google_%22G%22_logo.svg.png',
                              width: 18,
                              height: 18,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.g_mobiledata, color: Colors.red);
                              },
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Tiếp tục với Google',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
          ),
          const SizedBox(height: 24),

          // Switch sign in / sign up
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isLogin ? 'Chưa có tài khoản? ' : 'Đã có tài khoản? ',
                style: const TextStyle(
                  color: Color(0xFF7E746B),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isLogin = !_isLogin;
                    _errorMessage = null;
                    _formKey.currentState?.reset();
                  });
                },
                child: Text(
                  _isLogin ? 'Đăng ký ngay' : 'Đăng nhập ngay',
                  style: const TextStyle(
                    color: Color(0xFFAF382B),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Label for forms
  Widget _buildFieldLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: Color(0xFFAF382B),
        letterSpacing: 1.5,
      ),
    );
  }

  // InputDecoration helper
  InputDecoration _buildInputDecoration({required String hint, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFB8B0A5), fontSize: 14),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE8E2D9)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE8E2D9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFAF382B), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFAF382B), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFAF382B), width: 1.5),
      ),
      errorStyle: const TextStyle(color: Color(0xFFAF382B), fontSize: 11, fontWeight: FontWeight.w500),
    );
  }

  // Forgot password dialog
  void _showForgotPasswordDialog() {
    final emailPopupController = TextEditingController(text: _emailController.text);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFDFBF7),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Khôi phục mật khẩu',
            style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF5C2A25)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Nhập địa chỉ email của bạn, chúng tôi sẽ gửi hướng dẫn khôi phục mật khẩu.',
                style: TextStyle(color: Color(0xFF7E746B), fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailPopupController,
                cursorColor: const Color(0xFFAF382B),
                style: const TextStyle(color: Color(0xFF2D2A26), fontSize: 14),
                decoration: _buildInputDecoration(hint: 'Nhập email của bạn'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Hủy',
                style: TextStyle(color: Color(0xFF7E746B), fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final email = emailPopupController.text.trim();
                if (email.isNotEmpty && email.contains('@')) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Đã gửi email khôi phục mật khẩu đến $email!'),
                      backgroundColor: const Color(0xFF006C4A),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAF382B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Gửi email', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}

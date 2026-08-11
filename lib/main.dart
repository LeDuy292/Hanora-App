import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_typography.dart';
import 'widgets/app_button.dart';
import 'services/auth_api.dart';
import 'main_navigation_screen.dart';
import 'login_page.dart';
import 'reader_page.dart';
import 'pronunciation_page.dart';
import 'quiz_page.dart';
import 'leaderboard_page.dart';
import 'upload_page.dart';
import 'admin_page.dart';
import 'ai_chat_page.dart';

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
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const LandingPage(),
      routes: {
        '/reader': (context) => const ReaderPage(),
        '/pronunciation': (context) => const PronunciationPage(),
        '/quiz': (context) => const QuizPage(),
        '/leaderboard': (context) => const LeaderboardPage(userName: 'Học viên'),
        '/upload': (context) => const UploadPage(),
        '/admin': (context) => const AdminPage(),
        '/ai': (context) => const AiChatPage(),
      },
    );
  }
}

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  bool _isCheckingSession = true;

  @override
  void initState() {
    super.initState();
    _checkExistingSession();
  }

  Future<void> _checkExistingSession() async {
    try {
      final user = await AuthApi.getCurrentUser();
      if (user != null && mounted) {
        final name = (user['displayName'] ?? user['username'] ?? user['email'] ?? 'Học viên').toString();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MainNavigationScreen(userName: name),
          ),
        );
        return;
      }
    } catch (_) {
      // Session invalid or token expired - stay on onboarding
    } finally {
      if (mounted) {
        setState(() => _isCheckingSession = false);
      }
    }
  }

  void _navigateToLogin(BuildContext context, {bool isLogin = true}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoginPage(initialIsLogin: isLogin),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final subTextColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl24, vertical: AppSpacing.lg16),
          child: Column(
            children: [
              // Top Brand Header
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.language_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm8),
                  RichText(
                    text: TextSpan(
                      style: AppTypography.titleLarge(color: textColor),
                      children: const [
                        TextSpan(text: 'Hano'),
                        TextSpan(
                          text: 'ra',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // Mobile Mascot Hero Animation Container
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.violet],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 36,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(4),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: Image.asset(
                        'assets/StreakImage.png',
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.workspace_premium_rounded,
                            size: 64,
                            color: AppColors.amber,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xxl32),

              // Headline & Subtitle
              Text(
                'Học Tiếng Trung\nThông Qua Văn Bản',
                textAlign: TextAlign.center,
                style: AppTypography.display(color: textColor),
              ),
              const SizedBox(height: AppSpacing.md12),
              Text(
                'Đọc tài liệu thông minh, tra từ vựng chú thích, luyện phát âm AI & ghi nhớ lâu dài bằng lặp lại ngắt quãng SRS.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyLarge(color: subTextColor),
              ),

              const SizedBox(height: AppSpacing.xl24),

              // Feature Pills
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFeatureBadge(
                    icon: Icons.picture_as_pdf_rounded,
                    label: 'Smart Reader',
                    color: AppColors.primary,
                  ),
                  _buildFeatureBadge(
                    icon: Icons.psychology_rounded,
                    label: 'AI Flashcards',
                    color: AppColors.violet,
                  ),
                  _buildFeatureBadge(
                    icon: Icons.mic_rounded,
                    label: 'AI Pronunciation',
                    color: AppColors.mint,
                  ),
                ],
              ),

              const Spacer(),

              // Primary & Secondary CTAs
              AppButton(
                text: 'BẮT ĐẦU NGAY',
                variant: AppButtonVariant.primary,
                height: 52,
                onPressed: () => _navigateToLogin(context, isLogin: false),
              ),
              const SizedBox(height: AppSpacing.md12),
              AppButton(
                text: 'TÔI ĐÃ CÓ TÀI KHOẢN',
                variant: AppButtonVariant.outlined,
                height: 52,
                onPressed: () => _navigateToLogin(context, isLogin: true),
              ),
              const SizedBox(height: AppSpacing.lg16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppSpacing.borderRadiusPill,
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium(color: color),
          ),
        ],
      ),
    );
  }
}

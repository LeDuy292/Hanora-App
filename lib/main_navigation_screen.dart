import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import 'reader_page.dart';
import 'quiz_page.dart';
import 'leaderboard_page.dart';
import 'upload_page.dart';
import 'pronunciation_page.dart';
import 'admin_page.dart';
import 'vocabulary_page.dart';
import 'ai_chat_page.dart';
import 'notifications_page.dart';
import 'services/document_api.dart';
import 'services/vocabulary_api.dart';
import 'services/practice_api.dart';
import 'services/leaderboard_api.dart';
import 'services/admin_api.dart';
import 'services/flashcard_api.dart';
import 'services/auth_api.dart';
import 'utils.dart';
import 'main.dart';

class MainNavigationScreen extends StatefulWidget {
  final String? userName;
  final VoidCallback? onLogout;

  const MainNavigationScreen({super.key, this.userName, this.onLogout});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final GlobalKey<_ReviewTabState> _reviewTabKey = GlobalKey<_ReviewTabState>();
  final GlobalKey<VocabularyPageState> _vocabularyTabKey =
      GlobalKey<VocabularyPageState>();
  int _currentIndex = 0;
  bool _isDarkMode = false;
  bool _isAdmin = false;
  String _dailyGoal = '90 phút';
  String _voiceSpeed = 'Bình thường';

  // State shared with tabs (e.g. mock vocabulary list)
  final List<Map<String, String>> _vocabularyList = [
    {
      'word': '学习',
      'pinyin': 'xuéxí',
      'meaning': 'Học tập, nghiên cứu',
      'level': 'HSK 1',
      'sentence': '我喜欢学习汉语。 (Tôi thích học tiếng Trung.)',
    },
    {
      'word': '喜欢',
      'pinyin': 'xǐhuan',
      'meaning': 'Thích, ưa thích',
      'level': 'HSK 1',
      'sentence': '我不喜欢喝茶。 (Tôi không thích uống trà.)',
    },
    {
      'word': '咖啡',
      'pinyin': 'kāfēi',
      'meaning': 'Cà phê',
      'level': 'HSK 1',
      'sentence': '我喝了一杯热咖啡。 (Tôi đã uống một ly cà phê nóng.)',
    },
    {
      'word': '重要',
      'pinyin': 'zhòngyào',
      'meaning': 'Quan trọng',
      'level': 'HSK 3',
      'sentence': '这件事非常重要。 (Việc này rất quan trọng.)',
    },
    {
      'word': '策略',
      'pinyin': 'cèlüè',
      'meaning': 'Chiến lược, sách lược',
      'level': 'HSK 4',
      'sentence': '制定新的商业策略。 (Hoạch định chiến lược kinh doanh mới.)',
    },
    {
      'word': '指挥',
      'pinyin': 'zhǐhuī',
      'meaning': 'Chỉ huy, điều khiển',
      'level': 'HSK 4',
      'sentence': '他在音乐会上指挥。 (Anh ấy chỉ huy trong buổi hòa nhạc.)',
    },
  ];

  late List<Widget> _pages;
  late String _currentUserName;

  @override
  void initState() {
    super.initState();
    _currentUserName = widget.userName ?? 'Học viên';
    _loadCurrentUserRole();
    _pages = [
      DashboardPage(
        userName: _currentUserName,
        onLogout: widget.onLogout,
        embedMode: true,
      ),
      ReviewTab(key: _reviewTabKey),
      VocabularyPage(
        key: _vocabularyTabKey,
        onFlashcardsChanged: () => _reviewTabKey.currentState?.refresh(),
      ),
      ProfileTab(
        userName: _currentUserName,
        isDarkMode: _isDarkMode,
        dailyGoal: _dailyGoal,
        voiceSpeed: _voiceSpeed,
        onLogout: _showLogoutDialog,
        onUserNameChanged: (val) {
          setState(() {
            _currentUserName = val;
          });
        },
        onDarkModeChanged: (val) {
          setState(() {
            _isDarkMode = val;
          });
        },
        onDailyGoalChanged: (val) {
          setState(() {
            _dailyGoal = val;
          });
        },
        onVoiceSpeedChanged: (val) {
          setState(() {
            _voiceSpeed = val;
          });
        },
      ),
    ];
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    if (index == 1) _reviewTabKey.currentState?.refresh();
    if (index == 2) _vocabularyTabKey.currentState?.loadVocabulary();
  }

  Future<void> _loadCurrentUserRole() async {
    try {
      final response = await AuthApi.getCurrentUser();
      final rawUser = response['user'] is Map
          ? response['user'] as Map
          : response;
      final role = (rawUser['role'] ?? rawUser['Role'] ?? '').toString();
      final displayName =
          (rawUser['displayName'] ??
                  rawUser['DisplayName'] ??
                  rawUser['username'] ??
                  rawUser['Username'])
              ?.toString();
      if (!mounted) return;
      setState(() {
        _isAdmin = role.toLowerCase() == 'admin';
        if (displayName != null && displayName.trim().isNotEmpty) {
          _currentUserName = displayName.trim();
        }
      });
    } catch (error) {
      debugPrint('Không thể tải phân quyền người dùng: $error');
      if (mounted) setState(() => _isAdmin = false);
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E293B)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: const [
              Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
              SizedBox(width: 10),
              Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng Hanora?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await AuthApi.logout();
                if (mounted) {
                  if (widget.onLogout != null) {
                    widget.onLogout!();
                  } else {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => LandingPage()),
                      (route) => false,
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Đăng xuất',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Re-initialize Profile Tab dynamically to reflect changes in settings
    _pages[3] = ProfileTab(
      userName: _currentUserName,
      isDarkMode: _isDarkMode,
      dailyGoal: _dailyGoal,
      voiceSpeed: _voiceSpeed,
      onLogout: _showLogoutDialog,
      onUserNameChanged: (val) {
        setState(() {
          _currentUserName = val;
        });
      },
      onDarkModeChanged: (val) {
        setState(() {
          _isDarkMode = val;
        });
      },
      onDailyGoalChanged: (val) {
        setState(() {
          _dailyGoal = val;
        });
      },
      onVoiceSpeedChanged: (val) {
        setState(() {
          _voiceSpeed = val;
        });
      },
    );

    return Scaffold(
      backgroundColor: _isDarkMode
          ? const Color(0xFF0F172A)
          : const Color(0xFFFAF8FF),
      appBar: AppBar(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(
              Icons.menu_rounded,
              color: _isDarkMode ? Colors.white70 : const Color(0xFF1E293B),
            ),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.language_rounded,
                color: Color(0xFF2563EB),
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Inter',
                  letterSpacing: -0.5,
                ),
                children: [
                  TextSpan(
                    text: 'Hano',
                    style: TextStyle(
                      color: _isDarkMode
                          ? Colors.white
                          : const Color(0xFF1E293B),
                    ),
                  ),
                  const TextSpan(
                    text: 'ra',
                    style: TextStyle(color: Color(0xFF2563EB)),
                  ),
                ],
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              Icons.notifications_none_rounded,
              color: _isDarkMode ? Colors.white70 : const Color(0xFF64748B),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsPage(),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _pages),
      drawer: _buildSideDrawer(context),
      bottomNavigationBar: _buildCustomBottomNavigationBar(),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'hanora-ai-chat',
        elevation: 4,
        highlightElevation: 6,
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AiChatPage()),
          );
        },
        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
        label: const Text(
          'Hanora AI',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildSideDrawer(BuildContext context) {
    final Color drawerBg = _isDarkMode
        ? const Color(0xFF0F172A)
        : const Color(0xFFF1F5F9);
    final Color cardBg = _isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final Color textColor = _isDarkMode
        ? Colors.white
        : const Color(0xFF0F172A);
    final Color subTextColor = _isDarkMode
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    return Drawer(
      backgroundColor: drawerBg,
      elevation: 0,
      width: 310,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Column(
        children: [
          // 1. Floating User Header Card with 28px Rounded Corners
          Container(
            margin: const EdgeInsets.fromLTRB(14, 48, 14, 8),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1E1B4B),
                  Color(0xFF2563EB),
                  Color(0xFF6D28D9),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Mascot Avatar with 3D Ring
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 26,
                            backgroundColor: const Color(0xFFEEF2FF),
                            child: Text(
                              _currentUserName.isNotEmpty
                                  ? _currentUserName
                                        .substring(0, 1)
                                        .toUpperCase()
                                  : 'H',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Text(
                            'LV 5',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Dark Mode Switch Button
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isDarkMode = !_isDarkMode;
                        });
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isDarkMode
                                  ? Icons.wb_sunny_rounded
                                  : Icons.nightlight_round,
                              color: Colors.amber,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isDarkMode ? 'Sáng' : 'Tối',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _currentUserName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Text(
                      'Học viên Hanora Pro',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_isAdmin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'ADMIN',
                          style: TextStyle(
                            fontSize: 8,
                            color: Colors.black87,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                // XP Bar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          'Mục tiêu ngày',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '350 / 500 XP',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.amber,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: 0.7,
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Gamified Quick Stats Bar (XP / Streak / Vocab count)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: _isDarkMode ? 0.2 : 0.04,
                    ),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMiniStat(
                    icon: Icons.bolt_rounded,
                    value: '350',
                    label: 'XP',
                    color: Colors.amber,
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    color: _isDarkMode
                        ? Colors.white12
                        : const Color(0xFFE2E8F0),
                  ),
                  _buildMiniStat(
                    icon: Icons.local_fire_department_rounded,
                    value: '7 ngày',
                    label: 'Streak',
                    color: const Color(0xFFF97316),
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    color: _isDarkMode
                        ? Colors.white12
                        : const Color(0xFFE2E8F0),
                  ),
                  _buildMiniStat(
                    icon: Icons.collections_bookmark_rounded,
                    value: '128',
                    label: 'Từ vựng',
                    color: const Color(0xFF10B981),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 4),

          // 3. Floating Menu Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              children: [
                _buildDrawerSectionTitle('TRANG CHÍNH', subTextColor),
                _buildDrawerItem(
                  icon: Icons.grid_view_rounded,
                  title: 'Trang chủ',
                  color: const Color(0xFF2563EB),
                  isSelected: _currentIndex == 0,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  onTap: () {
                    Navigator.pop(context);
                    _selectTab(0);
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.psychology_rounded,
                  title: 'Ôn tập (SRS)',
                  subtitle: 'Ghi nhớ lặp lại ngắt quãng',
                  color: const Color(0xFF7C3AED),
                  isSelected: _currentIndex == 1,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  badge: 'SRS',
                  badgeColor: const Color(0xFF7C3AED),
                  onTap: () {
                    Navigator.pop(context);
                    _selectTab(1);
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.auto_stories_rounded,
                  title: 'Sổ tay từ vựng',
                  subtitle: 'Tra cứu & Quản lý bộ thẻ',
                  color: const Color(0xFF10B981),
                  isSelected: _currentIndex == 2,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  onTap: () {
                    Navigator.pop(context);
                    _selectTab(2);
                  },
                ),

                const SizedBox(height: 10),
                _buildDrawerSectionTitle(
                  'CÔNG CỤ HỌC THÔNG MINH',
                  subTextColor,
                ),
                _buildDrawerItem(
                  icon: Icons.picture_as_pdf_rounded,
                  title: 'Smart PDF Reader',
                  subtitle: 'OCR & Tra từ bấm trực tiếp',
                  color: const Color(0xFF2563EB),
                  isSelected: false,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  badge: 'NEW',
                  badgeColor: const Color(0xFF2563EB),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ReaderPage(),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.mic_rounded,
                  title: 'Luyện phát âm AI',
                  subtitle: 'Đánh giá độ chuẩn giọng nói',
                  color: const Color(0xFFF43F5E),
                  isSelected: false,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  badge: 'AI',
                  badgeColor: const Color(0xFFF43F5E),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PronunciationPage(),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Trợ lý Hanora AI',
                  subtitle: 'Hỏi đáp ngữ pháp & từ vựng',
                  color: const Color(0xFF8B5CF6),
                  isSelected: false,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  badge: 'HOT',
                  badgeColor: const Color(0xFF8B5CF6),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AiChatPage(),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.quiz_rounded,
                  title: 'Kiểm tra AI (Quiz)',
                  subtitle: 'Thử thách năng lực HSK',
                  color: const Color(0xFF6366F1),
                  isSelected: false,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const QuizPage()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.cloud_upload_rounded,
                  title: 'Tải lên tài liệu',
                  subtitle: 'Upload file PDF/Ảnh mới',
                  color: const Color(0xFF0EA5E9),
                  isSelected: false,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UploadPage(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 10),
                _buildDrawerSectionTitle('CỘNG ĐỒNG & HỆ THỐNG', subTextColor),
                _buildDrawerItem(
                  icon: Icons.emoji_events_rounded,
                  title: 'Bảng xếp hạng',
                  subtitle: 'Top học viên xuất sắc',
                  color: const Color(0xFFF59E0B),
                  isSelected: false,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  cardBg: cardBg,
                  badge: 'TOP',
                  badgeColor: const Color(0xFFF59E0B),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            LeaderboardPage(userName: _currentUserName),
                      ),
                    );
                  },
                ),

                if (_isAdmin)
                  _buildDrawerItem(
                    icon: Icons.admin_panel_settings_rounded,
                    title: 'Quản trị (Admin)',
                    subtitle: 'Quản lý người dùng & hệ thống',
                    color: const Color(0xFFDC2626),
                    isSelected: false,
                    textColor: textColor,
                    subTextColor: subTextColor,
                    cardBg: cardBg,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AdminPage(),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),

          // 4. Logout Action at bottom
          Padding(
            padding: const EdgeInsets.all(14),
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                _showLogoutDialog();
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _isDarkMode
                      ? const Color(0xFF451A1A)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(
                      Icons.logout_rounded,
                      color: Color(0xFFEF4444),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Đăng xuất tài khoản',
                      style: TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDrawerSectionTitle(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 6, top: 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color color,
    required bool isSelected,
    required Color textColor,
    required Color subTextColor,
    required Color cardBg,
    String? badge,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isSelected
            ? color.withValues(alpha: 0.14)
            : (_isDarkMode
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.white.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? color.withValues(alpha: 0.3)
              : (_isDarkMode
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.03)),
          width: 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Active Indicator Pill
              if (isSelected)
                Positioned(
                  left: 4,
                  child: Container(
                    width: 4,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                colors: [color, color.withValues(alpha: 0.8)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: isSelected
                            ? null
                            : color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        icon,
                        color: isSelected ? Colors.white : color,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w900
                                  : FontWeight.w800,
                              color: isSelected ? color : textColor,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: subTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (badgeColor ?? color).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: badgeColor ?? color,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          top: BorderSide(
            color: _isDarkMode
                ? const Color(0xFF334155)
                : const Color(0xFFF1F5F9),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildBottomTabItem(0, Icons.school_rounded, 'Trang chủ'),
              _buildBottomTabItem(1, Icons.psychology_rounded, 'Ôn tập'),
              _buildBottomTabItem(2, Icons.menu_book_rounded, 'Từ vựng'),
              _buildBottomTabItem(3, Icons.person_rounded, 'Hồ sơ'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomTabItem(int index, IconData icon, String label) {
    final bool isSelected = _currentIndex == index;
    final Color activeColor = const Color(0xFF2563EB);
    final Color inactiveColor = _isDarkMode
        ? Colors.white54
        : const Color(0xFF64748B);

    return InkWell(
      onTap: () => _selectTab(index),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected
                    ? activeColor.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: isSelected ? activeColor : inactiveColor,
                size: 20,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 1. REVIEW TAB (ÔN TẬP)
// ==========================================
class ReviewTab extends StatefulWidget {
  const ReviewTab({super.key});

  @override
  State<ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends State<ReviewTab>
    with SingleTickerProviderStateMixin {
  int _activeDeckIndex = -1; // -1 means showing deck list
  int _currentCardIndex = 0;
  bool _isFlipped = false;
  String _studyMode =
      ''; // '' (selector), 'flashcard', 'write', 'match', 'quiz'
  bool _isLoadingDecks = false;

  bool _isLoading = false;
  List<Map<String, dynamic>> _decks = [];

  // Custom Flip animation controller for Flashcard Mode
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  // Write Mode State
  final TextEditingController _writeController = TextEditingController();
  bool _writeChecked = false;
  bool _writeCorrect = false;

  // Match Mode State
  List<Map<String, dynamic>> _matchTiles = [];
  int? _selectedTileIndex;
  final List<int> _matchedTileIndices = [];

  // Quiz Mode State
  List<String> _quizOptions = [];
  String? _selectedQuizOption;
  bool _quizAnswered = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _flipAnimation = Tween<double>(begin: 0, end: math.pi).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
    _loadDecks();
  }

  Future<void> _loadDecks() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final decksData = await FlashcardApi.getUserDecks();
      if (!mounted) return;
      if (decksData != null) {
        final List<Map<String, dynamic>> loadedDecks = [];
        final List<Color> colors = [
          Colors.blue,
          Colors.green,
          Colors.purple,
          Colors.orange,
          Colors.red,
          Colors.teal,
        ];
        for (int i = 0; i < decksData.length; i++) {
          final d = decksData[i];
          final deckId = d['id'];

          final cardsData = await FlashcardApi.getUserFlashcards(
            deckId: deckId,
          );
          final List<Map<String, dynamic>> cardsList = [];
          if (cardsData != null) {
            for (var c in cardsData) {
              cardsList.add(_mapCard(c));
            }
          }

          loadedDecks.add({
            'id': deckId,
            'name': d['name'] ?? '',
            'desc': d['description'] ?? d['source'] ?? 'Không có mô tả',
            'count': d['totalWords'] ?? 0,
            'progress': d['masteredWords'] ?? 0,
            'color': colors[i % colors.length],
            'words': cardsList,
          });
        }
        setState(() {
          _decks = loadedDecks;
        });
      }
    } catch (e) {
      debugPrint('Error loading decks: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Map<String, dynamic> _mapCard(dynamic value) {
    final card = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    final examples = card['examples'];
    String example = '';
    if (examples is List && examples.isNotEmpty && examples.first is Map) {
      final first = examples.first as Map;
      example = (first['zhText'] ?? first['ZhText'] ?? '').toString();
    }
    return {
      ...card,
      'id': card['id'] ?? card['Id'],
      'word': (card['text'] ?? card['word'] ?? card['Text'] ?? '').toString(),
      'pinyin': (card['pinyin'] ?? card['Pinyin'] ?? '').toString(),
      'meaning':
          (card['translation'] ?? card['meaning'] ?? card['Translation'] ?? '')
              .toString(),
      'example': example,
    };
  }

  int? _intValue(dynamic value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  void _openDeck(int index, String mode) {
    final words = _decks[index]['words'] as List;
    if (words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bộ thẻ này chưa có từ vựng.')),
      );
      return;
    }
    setState(() {
      _activeDeckIndex = index;
      _studyMode = mode;
      _currentCardIndex = 0;
      _isFlipped = false;
    });
    _flipController.reset();
  }

  Future<void> _startSrs(int index) async {
    final deckId = _intValue(_decks[index]['id']);
    if (deckId == null) return;
    setState(() => _isLoading = true);
    try {
      final data = await FlashcardApi.getReviewCards(deckId: deckId);
      if (!mounted) return;
      final cards = (data ?? []).map(_mapCard).toList();
      if (cards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hiện chưa có thẻ đến hạn ôn SRS.')),
        );
        return;
      }
      setState(() {
        _decks[index]['words'] = cards;
        _decks[index]['count'] = cards.length;
      });
      _openDeck(index, 'srs');
    } catch (error) {
      if (mounted) _showActionError('Không tải được phiên học', error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showActionError(String prefix, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$prefix: ${error.toString().replaceFirst('Exception: ', '')}',
        ),
        backgroundColor: const Color(0xFFDC2626),
      ),
    );
  }

  Future<void> _handleDeckAction(String action, int index) async {
    switch (action) {
      case 'view':
        await _showDeckWords(index);
        return;
      case 'add':
        await _showAddWords(index);
        return;
      case 'edit':
        await _showEditDeck(index);
        return;
      case 'duplicate':
        await _duplicateDeck(index);
        return;
      case 'delete':
        await _deleteDeck(index);
        return;
    }
  }

  Future<void> _showEditDeck(int index) async {
    final deck = _decks[index];
    final name = TextEditingController(text: deck['name']?.toString() ?? '');
    final description = TextEditingController(
      text: deck['desc']?.toString() ?? '',
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sửa bộ thẻ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Tên bộ thẻ'),
            ),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Mô tả'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (accepted != true || name.text.trim().isEmpty) return;
    final id = _intValue(deck['id']);
    if (id == null) return;
    try {
      await FlashcardApi.updateDeck(
        id,
        name.text.trim(),
        description.text.trim(),
      );
      await refresh();
    } catch (error) {
      if (mounted) _showActionError('Không sửa được bộ thẻ', error);
    }
  }

  Future<void> _showAddWords(int index) async {
    final controller = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thêm từ vào bộ thẻ'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Nhập từ, cách nhau bằng dấu phẩy hoặc xuống dòng',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    final words = controller.text
        .split(RegExp(r'[,;\n]+'))
        .map((word) => word.trim())
        .where((word) => word.isNotEmpty)
        .toSet()
        .toList();
    if (accepted != true || words.isEmpty) return;
    final id = _intValue(_decks[index]['id']);
    if (id == null) return;
    try {
      final result = await FlashcardApi.bulkAddCards(deckId: id, words: words);
      if (result?['success'] != true)
        throw Exception('Không có từ nào được thêm.');
      await refresh();
    } catch (error) {
      if (mounted) _showActionError('Không thêm được từ', error);
    }
  }

  Future<void> _duplicateDeck(int index) async {
    final id = _intValue(_decks[index]['id']);
    if (id == null) return;
    try {
      await FlashcardApi.duplicateDeck(id);
      await refresh();
    } catch (error) {
      if (mounted) _showActionError('Không sao chép được bộ thẻ', error);
    }
  }

  Future<void> _deleteDeck(int index) async {
    final deck = _decks[index];
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa bộ thẻ?'),
        content: Text('Bạn có chắc muốn xóa "${deck['name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (accepted != true) return;
    final id = _intValue(deck['id']);
    if (id == null) return;
    try {
      await FlashcardApi.deleteDeck(id);
      await refresh();
    } catch (error) {
      if (mounted) _showActionError('Không xóa được bộ thẻ', error);
    }
  }

  Future<void> _showDeckWords(int index) async {
    final deck = _decks[index];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final cards = deck['words'] as List;
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.78,
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      '${deck['name']} (${cards.length} thẻ)',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    trailing: IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: cards.isEmpty
                        ? const Center(child: Text('Bộ thẻ chưa có từ.'))
                        : ListView.separated(
                            itemCount: cards.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, cardIndex) {
                              final card = cards[cardIndex] as Map;
                              return ListTile(
                                title: Text(
                                  (card['word'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  '${card['pinyin'] ?? ''} · ${card['meaning'] ?? ''}',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Xóa thẻ',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Color(0xFFDC2626),
                                  ),
                                  onPressed: () async {
                                    final cardId = _intValue(card['id']);
                                    if (cardId == null) return;
                                    try {
                                      await FlashcardApi.removeCard(cardId);
                                      cards.removeAt(cardIndex);
                                      deck['count'] = cards.length;
                                      if (mounted) setState(() {});
                                      setSheetState(() {});
                                    } catch (error) {
                                      if (mounted)
                                        _showActionError(
                                          'Không xóa được thẻ',
                                          error,
                                        );
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> refresh() async {
    if (!mounted) return;
    setState(() {
      _activeDeckIndex = -1;
      _currentCardIndex = 0;
      _studyMode = '';
    });
    await _loadDecks();
  }

  @override
  void dispose() {
    _flipController.dispose();
    _writeController.dispose();
    super.dispose();
  }

  // Flashcards Flipping helper
  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  // Quiz Generation helper
  void _initQuizMode(List words) {
    _quizAnswered = false;
    _selectedQuizOption = null;

    final correctWord = words[_currentCardIndex];
    final String correctMeaning = safeString(correctWord['meaning']);

    // Extract meanings from other words
    final List<String> allMeanings = words
        .map<String>((w) => safeString(w['meaning']))
        .toList();
    allMeanings.remove(correctMeaning);
    allMeanings.shuffle();

    final List<String> distractors = allMeanings.take(3).toList();
    final List<String> fallbacks = [
      'Cà phê',
      'Binh lính',
      'Rút lui',
      'Chiến đấu',
      'Chỉ huy',
    ];

    for (final f in fallbacks) {
      if (distractors.length < 3 &&
          f != correctMeaning &&
          !distractors.contains(f)) {
        distractors.add(f);
      }
    }

    _quizOptions = [correctMeaning, ...distractors];
    _quizOptions.shuffle();
  }

  // Match Game Generation helper
  void _initMatchMode(List words) {
    _matchedTileIndices.clear();
    _selectedTileIndex = null;
    _matchTiles = [];

    // Use up to 4 words from deck
    final List listToUse = words.take(4).toList();

    for (int i = 0; i < listToUse.length; i++) {
      final w = listToUse[i];
      _matchTiles.add({
        'id': i,
        'text': w['word']!,
        'pairId': i,
        'type': 'word',
      });
      _matchTiles.add({
        'id': i + 100,
        'text': safeString(w['meaning']),
        'pairId': i,
        'type': 'meaning',
      });
    }

    _matchTiles.shuffle();
  }

  // Complete deck alerts
  void _showDeckCompleteDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            '🎉 Hoàn thành bài ôn tập!',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'Chúc mừng! Bạn đã hoàn thành chế độ học này xuất sắc và tích lũy thêm +50 XP vào cấp độ cá nhân.',
                style: TextStyle(height: 1.4),
              ),
              SizedBox(height: 12),
              Text(
                'Thứ hạng của bạn đã được cập nhật.',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _studyMode = '';
                  _activeDeckIndex = -1; // back to deck list
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Xác nhận',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // Navigation handlers
  Future<void> _nextCard(bool mastered, List words) async {
    if (_studyMode == 'srs' && words.isNotEmpty) {
      final current = words[_currentCardIndex] as Map;
      final cardId = _intValue(current['id']);
      if (cardId != null) {
        try {
          await FlashcardApi.submitReview(cardId, mastered ? 0 : 1, 0);
        } catch (error) {
          if (mounted) _showActionError('Không lưu được kết quả ôn tập', error);
          return;
        }
      }
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mastered ? '🎯 Đã ghi nhớ từ!' : '🔁 Sẽ ôn tập lại từ này.',
        ),
        duration: const Duration(milliseconds: 1000),
        behavior: SnackBarBehavior.floating,
        backgroundColor: mastered
            ? const Color(0xFF10B981)
            : const Color(0xFFF59E0B),
      ),
    );

    if (_isFlipped) {
      _flipController.reverse();
      _isFlipped = false;
    }

    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          if (_currentCardIndex < words.length - 1) {
            _currentCardIndex++;
            if (_studyMode == 'quiz') {
              _initQuizMode(words);
            } else if (_studyMode == 'write') {
              _writeController.clear();
              _writeChecked = false;
            }
          } else {
            _showDeckCompleteDialog();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_activeDeckIndex == -1) {
      return _buildDeckList();
    }

    if (_activeDeckIndex < 0 || _activeDeckIndex >= _decks.length) {
      return _buildDeckList();
    }

    final deck = _decks[_activeDeckIndex];
    final words = deck['words'] as List;

    if (words.isEmpty) {
      return _buildEmptyDeckScreen(deck);
    }

    if (_studyMode.isEmpty) {
      return _buildModeSelectorScreen(deck);
    }

    final currentWord = words[_currentCardIndex];

    switch (_studyMode) {
      case 'flashcard':
      case 'srs':
        return _buildFlashcardScreen(deck, currentWord, words);
      case 'write':
        return _buildWriteScreen(deck, currentWord, words);
      case 'match':
        return _buildMatchScreen(deck, words);
      case 'quiz':
        return _buildQuizScreen(deck, currentWord, words);
      default:
        return _buildModeSelectorScreen(deck);
    }
  }

  // 1. DECK SELECTION PAGE
  Widget _buildDeckList() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'HỌC QUA FLASHCARDS',
            style: TextStyle(
              color: Color(0xFF2563EB),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Lựa chọn Bộ Thẻ',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),

          _isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(color: Colors.blueAccent),
                  ),
                )
              : _decks.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text(
                      'Chưa có bộ thẻ nào. Hãy tạo bộ thẻ mới nhé!',
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _decks.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final deck = _decks[index];
                    final Color deckColor = deck['color'];
                    final double deckCount =
                        (deck['count'] as num?)?.toDouble() ?? 0;
                    final double deckProgress =
                        (deck['progress'] as num?)?.toDouble() ?? 0;
                    final double progressFactor = deckCount > 0
                        ? (deckProgress / deckCount).clamp(0.0, 1.0)
                        : 0.0;

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.01),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: () {
                            final words = deck['words'] as List;
                            if (words.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Bộ thẻ này chưa có từ. Hãy thêm từ trong Sổ tay từ vựng.',
                                  ),
                                ),
                              );
                              return;
                            }
                            setState(() {
                              _activeDeckIndex = index;
                              _studyMode = ''; // Go to selector
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: deckColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        deck['name'],
                                        style: TextStyle(
                                          color: deckColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${deck['count']} thẻ',
                                          style: const TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          tooltip: 'Quản lý bộ thẻ',
                                          onSelected: (action) =>
                                              _handleDeckAction(action, index),
                                          itemBuilder: (context) => const [
                                            PopupMenuItem(
                                              value: 'view',
                                              child: Text('Xem danh sách từ'),
                                            ),
                                            PopupMenuItem(
                                              value: 'add',
                                              child: Text('Thêm từ'),
                                            ),
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Sửa thông tin'),
                                            ),
                                            PopupMenuItem(
                                              value: 'duplicate',
                                              child: Text('Sao chép bộ thẻ'),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Xóa bộ thẻ'),
                                            ),
                                          ],
                                          icon: const Icon(
                                            Icons.more_horiz_rounded,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  deck['desc'],
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Độ hoàn thành:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF475569),
                                      ),
                                    ),
                                    Text(
                                      '${deck['progress']} / ${deck['count']}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        color: deckColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: progressFactor,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: deckColor,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _openDeck(index, 'flashcard'),
                                        icon: const Icon(Icons.layers_outlined),
                                        label: const Text('ĐỌC THẺ'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: () => _startSrs(index),
                                        icon: const Icon(
                                          Icons.menu_book_rounded,
                                        ),
                                        label: const Text('HỌC TỪ'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildEmptyDeckScreen(Map<String, dynamic> deck) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.style_outlined,
              size: 64,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 16),
            Text(
              (deck['name'] ?? 'Bộ thẻ').toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bộ thẻ này chưa có từ vựng.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => setState(() => _activeDeckIndex = -1),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Quay lại danh sách'),
            ),
          ],
        ),
      ),
    );
  }

  // 2. CHOOSE STUDY MODE PAGE
  Widget _buildModeSelectorScreen(Map<String, dynamic> deck) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF1E293B),
                ),
                onPressed: () => setState(() => _activeDeckIndex = -1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  deck['name'],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'CHỌN CHẾ ĐỘ ÔN TẬP',
            style: TextStyle(
              color: Color(0xFF2563EB),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),

          _buildModeSelectorCard(
            title: 'Chế độ Lật Thẻ (Flashcard)',
            desc:
                'Ôn tập truyền thống bằng cách lật thẻ từ vựng và tự đánh giá độ ghi nhớ của bản thân.',
            icon: Icons.style_rounded,
            color: const Color(0xFF3B82F6),
            onTap: () {
              setState(() {
                _studyMode = 'flashcard';
                _currentCardIndex = 0;
                _isFlipped = false;
              });
            },
          ),
          const SizedBox(height: 12),
          _buildModeSelectorCard(
            title: 'Chế độ Viết Chữ (Writing)',
            desc:
                'Luyện gõ dịch nghĩa hoặc phiên âm của Hán tự để khắc sâu khả năng phản xạ từ vựng.',
            icon: Icons.edit_note_rounded,
            color: const Color(0xFFF59E0B),
            onTap: () {
              setState(() {
                _studyMode = 'write';
                _currentCardIndex = 0;
                _writeController.clear();
                _writeChecked = false;
              });
            },
          ),
          const SizedBox(height: 12),
          _buildModeSelectorCard(
            title: 'Chế độ Ghép Cặp (Match)',
            desc:
                'Trò chơi mini game ghép cặp Hán tự với dịch nghĩa của chúng sao cho hoàn thành sớm nhất.',
            icon: Icons.grid_view_rounded,
            color: const Color(0xFF10B981),
            onTap: () {
              setState(() {
                _studyMode = 'match';
                _initMatchMode(deck['words']);
              });
            },
          ),
          const SizedBox(height: 12),
          _buildModeSelectorCard(
            title: 'Chế độ Trắc Nghiệm (Quiz)',
            desc:
                'Chọn dịch nghĩa chính xác cho từ vựng trong số 4 phương án trả lời được chuẩn bị.',
            icon: Icons.fact_check_rounded,
            color: const Color(0xFF6366F1),
            onTap: () {
              setState(() {
                _studyMode = 'quiz';
                _currentCardIndex = 0;
                _initQuizMode(deck['words']);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelectorCard({
    required String title,
    required String desc,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 3. FLASHCARDS STUDY MODE
  Widget _buildFlashcardScreen(
    Map<String, dynamic> deck,
    Map<String, dynamic> currentWord,
    List words,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStudyHeader(deck, 'CHẾ ĐỘ LẬT THẺ', words),
          const SizedBox(height: 24),

          // Interactive 3D perspective flip container
          Expanded(
            child: GestureDetector(
              onTap: _flipCard,
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final angle = _flipAnimation.value;
                  final bool isFront = angle < math.pi / 2;

                  return Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    alignment: Alignment.center,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      child: isFront
                          ? _buildCardFront(
                              currentWord['word']!,
                              currentWord['pinyin']!,
                            )
                          : Transform(
                              transform: Matrix4.identity()..rotateY(math.pi),
                              alignment: Alignment.center,
                              child: _buildCardBack(
                                safeString(currentWord['word']),
                                safeString(currentWord['pinyin']),
                                safeString(currentWord['meaning']),
                                safeString(currentWord['example']),
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),

          if (!_isFlipped) ...[
            TextButton.icon(
              onPressed: _flipCard,
              icon: const Icon(Icons.flip_rounded, size: 16),
              label: const Text('Lật thẻ xem đáp án'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF2563EB),
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _nextCard(false, words),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFEF3C7),
                      foregroundColor: const Color(0xFFD97706),
                      side: const BorderSide(color: Color(0xFFFDE68A)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Cần học lại',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _nextCard(true, words),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD1FAE5),
                      foregroundColor: const Color(0xFF059669),
                      side: const BorderSide(color: Color(0xFFA7F3D0)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Đã thuộc',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // 4. WRITE STUDY MODE
  Widget _buildWriteScreen(
    Map<String, dynamic> deck,
    Map<String, dynamic> currentWord,
    List words,
  ) {
    final Color orange = const Color(0xFFF59E0B);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStudyHeader(deck, 'CHẾ ĐỘ VIẾT CHỮ', words),
          const SizedBox(height: 24),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Text(
                      safeString(currentWord['word']),
                      style: const TextStyle(
                        fontSize: 60,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Pinyin: [ ${safeString(currentWord['pinyin'])} ]',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  const Text(
                    'NHẬP NGHĨA TIẾNG VIỆT HOẶC PHIÊN ÂM:',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF94A3B8),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),

                  TextField(
                    controller: _writeController,
                    enabled: !_writeChecked,
                    decoration: InputDecoration(
                      hintText: 'Nhập dịch nghĩa hoặc pinyin...',
                      hintStyle: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      fillColor: const Color(0xFFF8FAFC),
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Feedback Display
                  if (_writeChecked) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _writeCorrect
                            ? const Color(0xFFD1FAE5)
                            : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _writeCorrect
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFFCA5A5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _writeCorrect
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                                color: _writeCorrect
                                    ? const Color(0xFF059669)
                                    : const Color(0xFFDC2626),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _writeCorrect
                                    ? 'Chính xác! 🎉'
                                    : 'Chưa đúng rồi 🔁',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: _writeCorrect
                                      ? const Color(0xFF065F46)
                                      : const Color(0xFF991B1B),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Đáp án đúng: ${safeString(currentWord['meaning'])} (${safeString(currentWord['pinyin'])})',
                            style: TextStyle(
                              fontSize: 13,
                              color: _writeCorrect
                                  ? const Color(0xFF065F46)
                                  : const Color(0xFF991B1B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Submit Actions
          if (!_writeChecked)
            ElevatedButton(
              onPressed: () async {
                final ans = _writeController.text.trim().toLowerCase();
                if (ans.isEmpty) return;

                final correctMeaning = safeString(
                  currentWord['meaning'],
                ).toLowerCase();
                final correctPinyin = safeString(
                  currentWord['pinyin'],
                ).toLowerCase();

                final cardId = _intValue(currentWord['id']);
                bool isCorrect =
                    ans == correctMeaning ||
                    ans == correctPinyin ||
                    correctMeaning.contains(ans);
                if (cardId != null) {
                  try {
                    final result = await FlashcardApi.submitWriteAnswer(
                      cardId,
                      _writeController.text.trim(),
                    );
                    isCorrect = result?['isCorrect'] == true;
                  } catch (error) {
                    if (mounted)
                      _showActionError('Không chấm được câu trả lời', error);
                    return;
                  }
                }
                if (!mounted) return;
                setState(() {
                  _writeChecked = true;
                  _writeCorrect = isCorrect;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Kiểm tra đáp án',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            )
          else
            ElevatedButton(
              onPressed: () => _nextCard(_writeCorrect, words),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Tiếp tục',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // 5. MATCH STUDY MODE
  Widget _buildMatchScreen(Map<String, dynamic> deck, List words) {
    final bool gameComplete = _matchedTileIndices.length == _matchTiles.length;
    final Color teal = const Color(0xFF10B981);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF1E293B),
                ),
                onPressed: () => setState(() => _studyMode = ''),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'CHẾ ĐỘ GHÉP CẶP',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Expanded(
            child: gameComplete
                ? Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🎉', style: TextStyle(fontSize: 64)),
                        const SizedBox(height: 16),
                        const Text(
                          'Trận đấu hoàn tất!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Bạn đã ghép chính xác tất cả các từ vựng và nghĩa tương ứng.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: () => _showDeckCompleteDialog(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Hoàn tất ôn tập',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.8,
                        ),
                    itemCount: _matchTiles.length,
                    itemBuilder: (context, index) {
                      final tile = _matchTiles[index];
                      final bool isMatched = _matchedTileIndices.contains(
                        index,
                      );
                      final bool isSelected = _selectedTileIndex == index;

                      if (isMatched) {
                        return const SizedBox.shrink(); // Hide matched tiles
                      }

                      return InkWell(
                        onTap: () {
                          if (_selectedTileIndex == null) {
                            setState(() {
                              _selectedTileIndex = index;
                            });
                          } else {
                            if (_selectedTileIndex == index) {
                              setState(() {
                                _selectedTileIndex = null;
                              });
                            } else {
                              final prevTile = _matchTiles[_selectedTileIndex!];
                              if (prevTile['pairId'] == tile['pairId'] &&
                                  prevTile['type'] != tile['type']) {
                                // Match success!
                                setState(() {
                                  _matchedTileIndices.add(_selectedTileIndex!);
                                  _matchedTileIndices.add(index);
                                  _selectedTileIndex = null;
                                });
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('🍀 Ghép cặp chính xác!'),
                                    duration: Duration(milliseconds: 600),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: Color(0xFF10B981),
                                  ),
                                );
                              } else {
                                // Mismatch
                                setState(() {
                                  _selectedTileIndex = null;
                                });
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      '❌ Chưa chính xác, hãy chọn lại.',
                                    ),
                                    duration: Duration(milliseconds: 600),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: Color(0xFFEF4444),
                                  ),
                                );
                              }
                            }
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFEFF6FF)
                                : Colors.white,
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFFE2E8F0),
                              width: isSelected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.01),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(8),
                          alignment: Alignment.center,
                          child: Text(
                            tile['text'],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: tile['type'] == 'word' ? 22 : 12,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // 6. QUIZ STUDY MODE
  Widget _buildQuizScreen(
    Map<String, dynamic> deck,
    Map<String, dynamic> currentWord,
    List words,
  ) {
    final Color indigo = const Color(0xFF6366F1);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStudyHeader(deck, 'CHẾ ĐỘ TRẮC NGHIỆM', words),
          const SizedBox(height: 24),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Text(
                      safeString(currentWord['word']),
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      '[ ${safeString(currentWord['pinyin'])} ]',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),
                  const Text(
                    'CHỌN DỊCH NGHĨA CHÍNH XÁC CỦA TỪ:',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF94A3B8),
                      letterSpacing: 0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Option choices list
                  ..._quizOptions.map((opt) {
                    final bool isCorrectOpt = opt == currentWord['meaning'];
                    final bool isSelected = _selectedQuizOption == opt;

                    Color cardColor = Colors.white;
                    Color borderColor = const Color(0xFFE2E8F0);
                    Color textColor = const Color(0xFF1E293B);

                    if (_quizAnswered) {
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
                        onTap: _quizAnswered
                            ? null
                            : () {
                                setState(() {
                                  _selectedQuizOption = opt;
                                });
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: cardColor,
                            border: Border.all(
                              color: borderColor,
                              width:
                                  isSelected || (_quizAnswered && isCorrectOpt)
                                  ? 2
                                  : 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  opt,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              if (_quizAnswered && isCorrectOpt)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: Color(0xFF10B981),
                                  size: 16,
                                )
                              else if (_quizAnswered &&
                                  isSelected &&
                                  !isCorrectOpt)
                                const Icon(
                                  Icons.cancel_rounded,
                                  color: Color(0xFFEF4444),
                                  size: 16,
                                ),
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

          // Action button
          if (!_quizAnswered)
            ElevatedButton(
              onPressed: () {
                if (_selectedQuizOption == null) return;
                setState(() {
                  _quizAnswered = true;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Xác nhận lựa chọn',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            )
          else
            ElevatedButton(
              onPressed: () {
                final bool correct =
                    _selectedQuizOption == currentWord['meaning'];
                _nextCard(correct, words);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Tiếp tục',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // Common Header helper for studying modes
  Widget _buildStudyHeader(
    Map<String, dynamic> deck,
    String modeTitle,
    List words,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF1E293B),
              ),
              onPressed: () => setState(() => _studyMode = ''),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    modeTitle,
                    style: TextStyle(
                      color: deck['color'],
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Từ ${_currentCardIndex + 1} / ${words.length}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Deck Progress bar
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(2),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: words.isEmpty
                ? 0.0
                : ((_currentCardIndex + 1) / words.length).clamp(0.0, 1.0),
            child: Container(color: deck['color']),
          ),
        ),
      ],
    );
  }

  Widget _buildCardFront(String word, String pinyin) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          word,
          style: const TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
            fontFamily: 'NotoSansSC',
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '[$pinyin]',
          style: const TextStyle(
            fontSize: 20,
            color: Color(0xFF2563EB),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildCardBack(
    String word,
    String pinyin,
    String meaning,
    String example,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          word,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF64748B),
          ),
        ),
        Text(
          '[$pinyin]',
          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        const Divider(height: 24, color: Color(0xFFF1F5F9)),
        const Text(
          'Ý NGHĨA',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          meaning,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        const Text(
          'VÍ DỤ',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            example,
            style: const TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: Color(0xFF475569),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 2. DICTIONARY TAB (TỪ ĐIỂN)
// ==========================================
class DictionaryTab extends StatefulWidget {
  final List<Map<String, String>> vocabularyList;
  const DictionaryTab({super.key, required this.vocabularyList});

  @override
  State<DictionaryTab> createState() => _DictionaryTabState();
}

class _DictionaryTabState extends State<DictionaryTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeLevelFilter = 'Tất cả';
  String _activeSourceFilter = 'Tất cả';
  bool _onlyStarred = false;

  // Pagination states
  int _currentPage = 1;
  int _pageSize = 5;

  bool _isLoading = false;
  late List<Map<String, dynamic>> _words = [];
  final List<String> _selectedWordKeys = [];
  final Map<String, bool> _starredState = {};

  final List<String> _sources = ['Tất cả'];

  @override
  void initState() {
    super.initState();
    _loadVocabulary();
  }

  @override
  void didUpdateWidget(covariant DictionaryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadVocabulary();
  }

  Future<void> _loadVocabulary() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final data = await VocabularyApi.getNotebookWords();
      if (!mounted) return;
      setState(() {
        _words = data
            .map((w) {
              final srsLevel = w['srsLevel'];

              final rawTranslation = w['translation']?.toString() ?? '';
              String displayMeaning = rawTranslation;
              if (rawTranslation.startsWith('[') &&
                  rawTranslation.endsWith(']')) {
                try {
                  final List decoded = jsonDecode(rawTranslation);
                  final List<String> meaningsList = [];
                  for (var m in decoded) {
                    if (m is Map) {
                      meaningsList.add(m['meaning']?.toString() ?? '');
                    } else {
                      meaningsList.add(m.toString());
                    }
                  }
                  displayMeaning = meaningsList
                      .where((m) => m.isNotEmpty)
                      .join(', ');
                } catch (_) {}
              }

              // Map level dynamically to HSK levels if possible, or fallback to HSK 1/Other
              String hskLevel = 'HSK 1';
              if (w['hskLevel'] != null) {
                hskLevel = 'HSK ${w['hskLevel']}';
              } else if (w['masteryLevel'] != null) {
                hskLevel = 'HSK ${w['masteryLevel']}';
              } else if (srsLevel != null) {
                hskLevel = 'HSK $srsLevel';
              }

              return {
                'id': w['id'],
                'userVocabularyId': w['userVocabularyId'],
                'word': w['text'] ?? '',
                'pinyin': w['pinyin'] ?? '',
                'meaning': displayMeaning,
                'level': hskLevel,
                'source': w['documentTitle'] ?? 'Sổ tay cá nhân',
                'starred': w['isFavorite'] ?? false,
                'difficulty': srsLevel != null ? 'Level $srsLevel' : 'Chưa học',
                'date': w['nextReviewDate'] ?? '',
                'example':
                    w['examples'] != null && (w['examples'] as List).isNotEmpty
                    ? w['examples'][0]['zhText'] ?? ''
                    : '',
                'examplePinyin': '',
                'exampleMeaning':
                    w['examples'] != null && (w['examples'] as List).isNotEmpty
                    ? w['examples'][0]['viText'] ?? ''
                    : '',
                'context': w['personalNote'] ?? '',
                'srs': srsLevel ?? 0,
              };
            })
            .toList()
            .cast<Map<String, dynamic>>();

        _starredState.clear();
        for (final item in _words) {
          _starredState[item['word']] = item['starred'] as bool;
        }

        final Set<String> uniqueSources = {'Tất cả'};
        for (final item in _words) {
          if (item['source'] != null && item['source'].toString().isNotEmpty) {
            uniqueSources.add(item['source'].toString());
          }
        }
        _sources.clear();
        _sources.addAll(uniqueSources);
      });
    } catch (e) {
      debugPrint('Error loading vocabulary: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _speakWord(String word) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.volume_up_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Text('Đang phát âm từ "$word"...'),
          ],
        ),
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2563EB),
      ),
    );
  }

  void _toggleStarred(String word) {
    setState(() {
      _starredState[word] = !(_starredState[word] ?? false);
    });
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _starredState[word] == true
              ? '⭐️ Đã thêm vào yêu thích.'
              : '☆ Đã bỏ yêu thích.',
        ),
        duration: const Duration(milliseconds: 1000),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _deleteWord(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Xóa từ vựng',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF5C2A25),
            ),
          ),
          content: Text(
            'Bạn có chắc chắn muốn xóa từ "${item['word']}" khỏi Sổ tay từ vựng? Việc này không ảnh hưởng đến tài liệu gốc.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Color(0xFF7E746B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final userVocabId = item['userVocabularyId'];
                if (userVocabId != null) {
                  await VocabularyApi.deleteWord(userVocabId);
                }
                if (!mounted) return;
                setState(() {
                  _words.remove(item);
                  _selectedWordKeys.remove(item['word']);
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã xóa từ "${item['word']}" khỏi sổ tay.'),
                    backgroundColor: const Color(0xFFAF382B),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAF382B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Xóa',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showWordDetail(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Top Character Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            safeString(item['word']),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          Text(
                            '[${safeString(item['pinyin'])}]',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Color(0xFF2563EB),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.volume_up_rounded,
                              color: Color(0xFF2563EB),
                              size: 28,
                            ),
                            onPressed: () =>
                                _speakWord(safeString(item['word'])),
                          ),
                          IconButton(
                            icon: Icon(
                              _starredState[item['word']] == true
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: Colors.amber,
                              size: 28,
                            ),
                            onPressed: () {
                              _toggleStarred(safeString(item['word']));
                              Navigator.pop(context);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 32, color: Color(0xFFF1F5F9)),

                  // Definition
                  const Text(
                    'DỊCH NGHĨA',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    safeString(item['meaning']),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Example Sentence
                  const Text(
                    'CÂU VÍ DỤ',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          safeString(item['example']),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          safeString(item['examplePinyin']),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          safeString(item['exampleMeaning']),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Context Note
                  if (item['context'] != null) ...[
                    const Text(
                      'NGỮ CẢNH HỌC TẬP',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      safeString(item['context']),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Details Grid metadata
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildMetaBlock(
                        'Mức độ',
                        safeString(item['difficulty']),
                        Colors.teal,
                      ),
                      _buildMetaBlock(
                        'Nguồn',
                        safeString(item['source']),
                        Colors.blue,
                      ),
                      _buildMetaBlock(
                        'Tiến độ SRS',
                        'Level ${item['srs']}/5',
                        Colors.purple,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMetaBlock(String label, String val, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            val,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  void _startBulkFlashcards() {
    if (_selectedWordKeys.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Ôn tập ${_selectedWordKeys.length} từ đã chọn',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          content: Text(
            'Bắt đầu ôn tập nhanh các từ vựng này dưới dạng thẻ Flashcard di động?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      '⚡ Khởi chạy phiên ôn tập Flashcard thành công!',
                    ),
                    backgroundColor: Color(0xFF10B981),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                setState(() {
                  _selectedWordKeys.clear();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Bắt đầu',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _createDeckFromSelected() {
    if (_selectedWordKeys.isEmpty) return;
    final textController = TextEditingController(
      text: 'Bộ từ vựng mới - ${DateTime.now().day}/${DateTime.now().month}',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Tạo bộ Flashcard',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tạo bộ thẻ mới chứa ${_selectedWordKeys.length} từ đã chọn.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                decoration: const InputDecoration(
                  labelText: 'Tên bộ thẻ',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '🎉 Bộ thẻ "${textController.text}" đã được tạo thành công!',
                    ),
                    backgroundColor: const Color(0xFF10B981),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                setState(() {
                  _selectedWordKeys.clear();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              child: const Text('Tạo'),
            ),
          ],
        );
      },
    );
  }

  void _bulkDelete() {
    if (_selectedWordKeys.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Xóa nhiều từ vựng',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF5C2A25),
            ),
          ),
          content: Text(
            'Bạn có chắc chắn muốn xóa ${_selectedWordKeys.length} từ đã chọn khỏi Sổ tay từ vựng?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final List<int> idsToDelete = _words
                    .where(
                      (w) =>
                          _selectedWordKeys.contains(w['word']) &&
                          w['userVocabularyId'] != null,
                    )
                    .map((w) => w['userVocabularyId'] as int)
                    .toList();
                if (idsToDelete.isNotEmpty) {
                  await VocabularyApi.bulkDeleteWords(idsToDelete);
                }
                if (!mounted) return;
                setState(() {
                  _words.removeWhere(
                    (w) => _selectedWordKeys.contains(w['word']),
                  );
                  _selectedWordKeys.clear();
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã xóa các từ vựng được chọn.'),
                    backgroundColor: Color(0xFFAF382B),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAF382B),
                foregroundColor: Colors.white,
              ),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Filter raw list
    final List<Map<String, dynamic>> filteredList = _words.where((w) {
      // Filter by HSK Level
      if (_activeLevelFilter != 'Tất cả' && w['level'] != _activeLevelFilter)
        return false;

      // Filter by Document Source
      if (_activeSourceFilter != 'Tất cả' && w['source'] != _activeSourceFilter)
        return false;

      // Filter by Starred Favorite
      if (_onlyStarred && _starredState[w['word']] != true) return false;

      // Filter by Search Query
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase().trim();
        final matchesWord = safeString(w['word']).toLowerCase().contains(query);
        final matchesPinyin = safeString(
          w['pinyin'],
        ).toLowerCase().contains(query);
        final matchesMeaning = safeString(
          w['meaning'],
        ).toLowerCase().contains(query);
        if (!matchesWord && !matchesPinyin && !matchesMeaning) return false;
      }
      return true;
    }).toList();

    // 2. Pagination calculation
    final int totalWords = filteredList.length;
    final int totalPages = (totalWords / _pageSize).ceil();
    final int actualTotalPages = totalPages > 0 ? totalPages : 1;

    // Bounds check current page
    if (_currentPage > actualTotalPages) {
      _currentPage = actualTotalPages;
    }

    final int startIndex = (_currentPage - 1) * _pageSize;
    final int endIndex = math.min(startIndex + _pageSize, totalWords);

    final List<Map<String, dynamic>> paginatedList = totalWords > 0
        ? filteredList.sublist(startIndex, endIndex)
        : [];

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: 16.0,
            right: 16.0,
            top: 16.0,
            bottom: 80.0,
          ), // space at bottom for floating action bar
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const Text(
                'SỔ TAY TỪ VỰNG CỦA BẠN',
                style: TextStyle(
                  color: Color(0xFF2563EB),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Quản Lý Từ Vựng',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  // Reset Filters indicator
                  if (_searchQuery.isNotEmpty ||
                      _activeLevelFilter != 'Tất cả' ||
                      _activeSourceFilter != 'Tất cả' ||
                      _onlyStarred)
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                          _activeLevelFilter = 'Tất cả';
                          _activeSourceFilter = 'Tất cả';
                          _onlyStarred = false;
                        });
                      },
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 14,
                        color: Color(0xFFAF382B),
                      ),
                      label: const Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFFAF382B),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(50, 30),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Search Text Input Box
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                      _currentPage = 1;
                    });
                  },
                  decoration: const InputDecoration(
                    hintText: 'Tìm từ vựng, pinyin, nghĩa dịch...',
                    hintStyle: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Document Source and Favorite Star Filter Options
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    // Star Filter Toggle Button
                    InkWell(
                      onTap: () {
                        setState(() {
                          _onlyStarred = !_onlyStarred;
                          _currentPage = 1;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _onlyStarred
                              ? const Color(0xFFFFFBEB)
                              : Colors.white,
                          border: Border.all(
                            color: _onlyStarred
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFFE2E8F0),
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _onlyStarred
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 14,
                              color: _onlyStarred
                                  ? const Color(0xFFD97706)
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Yêu thích',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _onlyStarred
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Document Source Filters list
                    ..._sources.map((src) {
                      final bool isSel = _activeSourceFilter == src;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _activeSourceFilter = src;
                              _currentPage = 1;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? const Color(0xFFEFF6FF)
                                  : Colors.white,
                              border: Border.all(
                                color: isSel
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFFE2E8F0),
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              src,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isSel
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // HSK Level Filters chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: ['Tất cả', 'HSK 1', 'HSK 2', 'HSK 3', 'HSK 4'].map((
                    lvl,
                  ) {
                    final bool isSel = _activeLevelFilter == lvl;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _activeLevelFilter = lvl;
                            _currentPage = 1;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isSel
                                ? const Color(0xFF2563EB)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            lvl,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isSel
                                  ? Colors.white
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),

              // Total Word Count and Multi-Select Checkbox header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đang hiển thị: ${startIndex + 1}-$endIndex của $totalWords từ',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  // Select all on page button
                  if (paginatedList.isNotEmpty)
                    InkWell(
                      onTap: () {
                        setState(() {
                          final pageKeys = paginatedList
                              .map((w) => w['word'] as String)
                              .toList();
                          final bool allSelected = pageKeys.every(
                            (k) => _selectedWordKeys.contains(k),
                          );

                          if (allSelected) {
                            // Unselect all on this page
                            _selectedWordKeys.removeWhere(
                              (k) => pageKeys.contains(k),
                            );
                          } else {
                            // Select all on this page
                            for (final k in pageKeys) {
                              if (!_selectedWordKeys.contains(k)) {
                                _selectedWordKeys.add(k);
                              }
                            }
                          }
                        });
                      },
                      child: Row(
                        children: [
                          Icon(
                            paginatedList
                                    .map((w) => w['word'] as String)
                                    .every((k) => _selectedWordKeys.contains(k))
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded,
                            size: 16,
                            color: const Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Chọn trang này',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Paginated Cards List of Vocabulary
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF2563EB),
                        ),
                      )
                    : paginatedList.isEmpty
                    ? const Center(
                        child: Text(
                          'Sổ tay trống hoặc không tìm thấy từ vựng.',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: paginatedList.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = paginatedList[index];
                          final String word = item['word'];
                          final bool isSelected = _selectedWordKeys.contains(
                            word,
                          );
                          final bool isStarred = _starredState[word] == true;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF93C5FD)
                                    : const Color(0xFFF1F5F9),
                                width: isSelected ? 1.5 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isSelected ? 0.03 : 0.01,
                                  ),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Multi-select Checkbox
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (isSelected) {
                                        _selectedWordKeys.remove(word);
                                      } else {
                                        _selectedWordKeys.add(word);
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.0,
                                    ),
                                    child: Icon(
                                      isSelected
                                          ? Icons.check_box_rounded
                                          : Icons
                                                .check_box_outline_blank_rounded,
                                      size: 20,
                                      color: isSelected
                                          ? const Color(0xFF2563EB)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // HSK Badge
                                Container(
                                  width: 48,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    item['level'],
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Main Info column
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            word,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '(${item['pinyin']})',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF2563EB),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item['meaning'],
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF475569),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),

                                // Right actions: Star, Speaker, Info, Delete
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        isStarred
                                            ? Icons.star_rounded
                                            : Icons.star_outline_rounded,
                                        color: isStarred
                                            ? Colors.amber
                                            : const Color(0xFF94A3B8),
                                        size: 18,
                                      ),
                                      onPressed: () => _toggleStarred(word),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.info_outline_rounded,
                                        color: Color(0xFF64748B),
                                        size: 18,
                                      ),
                                      onPressed: () => _showWordDetail(item),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Color(0xFFEF4444),
                                        size: 18,
                                      ),
                                      onPressed: () => _deleteWord(item),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),

              // Pagination controls panel
              if (totalPages > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Page size dropdown
                    Row(
                      children: [
                        const Text(
                          'Hiện:',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButton<int>(
                            value: _pageSize,
                            items: [5, 10, 15].map((size) {
                              return DropdownMenuItem<int>(
                                value: size,
                                child: Text(
                                  '$size dòng',
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _pageSize = val;
                                  _currentPage = 1;
                                });
                              }
                            },
                            underline: const SizedBox(),
                            icon: const Icon(
                              Icons.arrow_drop_down_rounded,
                              size: 14,
                            ),
                            isDense: true,
                          ),
                        ),
                      ],
                    ),

                    // Navigation buttons
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                          ),
                          onPressed: _currentPage > 1
                              ? () => setState(() => _currentPage--)
                              : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32),
                        ),

                        // Page indicators (simplified list display)
                        ...List.generate(actualTotalPages, (index) {
                          final int pageNum = index + 1;
                          final bool isCurrent = _currentPage == pageNum;
                          return InkWell(
                            onTap: () => setState(() => _currentPage = pageNum),
                            child: Container(
                              width: 24,
                              height: 24,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? const Color(0xFF2563EB)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$pageNum',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isCurrent
                                      ? Colors.white
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ),
                          );
                        }),

                        IconButton(
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                          ),
                          onPressed: _currentPage < actualTotalPages
                              ? () => setState(() => _currentPage++)
                              : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),

        // 5. BULK FLOATING ACTIONS BAR AT BOTTOM
        if (_selectedWordKeys.isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đã chọn: ${_selectedWordKeys.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      // Review Button
                      ElevatedButton.icon(
                        onPressed: _startBulkFlashcards,
                        icon: const Icon(Icons.school_rounded, size: 12),
                        label: const Text('Ôn tập'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Create Flashcard Deck Button
                      ElevatedButton.icon(
                        onPressed: _createDeckFromSelected,
                        icon: const Icon(Icons.add_rounded, size: 12),
                        label: const Text('+ Thẻ'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Delete Selected Button
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFEF4444),
                        ),
                        onPressed: _bulkDelete,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white12,
                          padding: const EdgeInsets.all(8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ==========================================
// 3. PROFILE TAB (HỒ SƠ)
// ==========================================
class ProfileTab extends StatefulWidget {
  final String userName;
  final bool isDarkMode;
  final String dailyGoal;
  final String voiceSpeed;
  final VoidCallback onLogout;
  final ValueChanged<bool> onDarkModeChanged;
  final ValueChanged<String> onDailyGoalChanged;
  final ValueChanged<String> onVoiceSpeedChanged;
  final ValueChanged<String> onUserNameChanged;

  const ProfileTab({
    super.key,
    required this.userName,
    required this.isDarkMode,
    required this.dailyGoal,
    required this.voiceSpeed,
    required this.onLogout,
    required this.onDarkModeChanged,
    required this.onDailyGoalChanged,
    required this.onVoiceSpeedChanged,
    required this.onUserNameChanged,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  // Modal Edit Profile
  void _showEditProfileDialog() {
    final TextEditingController nameCtrl = TextEditingController(
      text: widget.userName,
    );
    final TextEditingController emailCtrl = TextEditingController(
      text: 'hanora@example.com',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: widget.isDarkMode
              ? const Color(0xFF1E293B)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Chỉnh sửa thông tin',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: widget.isDarkMode ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(
                  color: widget.isDarkMode ? Colors.white : Colors.black,
                ),
                decoration: InputDecoration(
                  labelText: 'Họ và tên',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon: const Icon(
                    Icons.person_rounded,
                    color: Color(0xFF64748B),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: widget.isDarkMode
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF2563EB)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailCtrl,
                style: TextStyle(
                  color: widget.isDarkMode ? Colors.white : Colors.black,
                ),
                decoration: InputDecoration(
                  labelText: 'Địa chỉ Email',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon: const Icon(
                    Icons.email_rounded,
                    color: Color(0xFF64748B),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: widget.isDarkMode
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF2563EB)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final newName = nameCtrl.text.trim();
                if (newName.isNotEmpty) {
                  widget.onUserNameChanged(newName);
                }
                Navigator.pop(context);
                _showSuccessToast('Đã lưu thông tin tài khoản! 🎉');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Lưu thay đổi',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // Modal Change Password
  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: widget.isDarkMode
              ? const Color(0xFF1E293B)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Đổi mật khẩu',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: widget.isDarkMode ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPasswordField('Mật khẩu hiện tại'),
              const SizedBox(height: 12),
              _buildPasswordField('Mật khẩu mới'),
              const SizedBox(height: 12),
              _buildPasswordField('Xác nhận mật khẩu mới'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessToast('Đổi mật khẩu thành công! 🔐');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Cập nhật',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPasswordField(String label) {
    return TextField(
      obscureText: true,
      style: TextStyle(color: widget.isDarkMode ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
        prefixIcon: const Icon(
          Icons.lock_rounded,
          color: Color(0xFF64748B),
          size: 20,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: widget.isDarkMode
                ? const Color(0xFF334155)
                : const Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2563EB)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  void _showDataManagementDialog(
    String title,
    String contentText,
    String confirmText,
    Color confirmColor,
    IconData icon,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: widget.isDarkMode
              ? const Color(0xFF1E293B)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(icon, color: confirmColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: widget.isDarkMode
                        ? Colors.white
                        : const Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            contentText,
            style: TextStyle(
              color: widget.isDarkMode
                  ? Colors.white70
                  : const Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessToast('$title thành công.');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: confirmColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                confirmText,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color cardBg = widget.isDarkMode
        ? const Color(0xFF1E293B)
        : Colors.white;
    final Color textColor = widget.isDarkMode
        ? Colors.white
        : const Color(0xFF1E293B);
    final Color dividerColor = widget.isDarkMode
        ? const Color(0xFF334155)
        : const Color(0xFFF1F5F9);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // User profile card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: widget.isDarkMode
                    ? Colors.transparent
                    : const Color(0xFFF1F5F9),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Avatar stack
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: const Color(0xFFEFF6FF),
                      child: Text(
                        widget.userName.isNotEmpty
                            ? widget.userName.substring(0, 1)
                            : 'H',
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.userName,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'hanora@example.com',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFF59E0B),
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Hanora Premium - HSK 4',
                        style: TextStyle(
                          color: Color(0xFFD97706),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // User statistics card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.isDarkMode
                    ? Colors.transparent
                    : const Color(0xFFF1F5F9),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: _buildStatItem('Tổng XP', '1,050', Colors.blue),
                ),
                Expanded(
                  child: _buildStatItem('Streak', '5 Ngày', Colors.orange),
                ),
                Expanded(
                  child: _buildStatItem('Từ đã lưu', '142 Từ', Colors.teal),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // TÀI KHOẢN Header
          Text(
            'TÀI KHOẢN',
            style: TextStyle(
              color: widget.isDarkMode
                  ? Colors.white60
                  : const Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),

          Material(
            color: cardBg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: widget.isDarkMode
                    ? Colors.transparent
                    : const Color(0xFFF1F5F9),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: textColor),
                  title: Text(
                    'Chỉnh sửa thông tin',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF64748B),
                  ),
                  onTap: _showEditProfileDialog,
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.lock_outline_rounded, color: textColor),
                  title: Text(
                    'Đổi mật khẩu',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF64748B),
                  ),
                  onTap: _showChangePasswordDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // THIẾT LẬP CÁ NHÂN Header
          Text(
            'THIẾT LẬP CÁ NHÂN',
            style: TextStyle(
              color: widget.isDarkMode
                  ? Colors.white60
                  : const Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),

          Material(
            color: cardBg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: widget.isDarkMode
                    ? Colors.transparent
                    : const Color(0xFFF1F5F9),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.dark_mode_rounded, color: textColor),
                  title: Text(
                    'Chế độ tối (Dark Mode)',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  trailing: Switch(
                    value: widget.isDarkMode,
                    onChanged: widget.onDarkModeChanged,
                    activeThumbColor: const Color(0xFF10B981),
                  ),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.track_changes_rounded, color: textColor),
                  title: Text(
                    'Mục tiêu hàng ngày',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.dailyGoal,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                  onTap: () => _changeDailyGoal(context),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.volume_up_rounded, color: textColor),
                  title: Text(
                    'Tốc độ phát âm',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.voiceSpeed,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                  onTap: () => _changeVoiceSpeed(context),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.language_rounded, color: textColor),
                  title: Text(
                    'Ngôn ngữ giao diện',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Tiếng Việt',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // QUẢN LÝ DỮ LIỆU Header
          Text(
            'QUẢN LÝ DỮ LIỆU',
            style: TextStyle(
              color: widget.isDarkMode
                  ? Colors.white60
                  : const Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),

          Material(
            color: cardBg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: widget.isDarkMode
                    ? Colors.transparent
                    : const Color(0xFFF1F5F9),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.delete_sweep_rounded,
                    color: Color(0xFFF59E0B),
                  ),
                  title: const Text(
                    'Xóa lịch sử học tập',
                    style: TextStyle(
                      color: Color(0xFFF59E0B),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () => _showDataManagementDialog(
                    'Xóa lịch sử',
                    'Toàn bộ tiến độ học tập và XP sẽ bị thiết lập lại. Sổ tay từ vựng của bạn vẫn được giữ nguyên.',
                    'Xóa dữ liệu',
                    const Color(0xFFF59E0B),
                    Icons.warning_rounded,
                  ),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: const Icon(
                    Icons.person_remove_rounded,
                    color: Color(0xFFEF4444),
                  ),
                  title: const Text(
                    'Xóa tài khoản',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () => _showDataManagementDialog(
                    'Xóa tài khoản',
                    'Tất cả dữ liệu cá nhân, từ vựng, tài liệu của bạn sẽ bị xóa vĩnh viễn và không thể khôi phục.',
                    'Xóa vĩnh viễn',
                    const Color(0xFFEF4444),
                    Icons.delete_forever_rounded,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Đăng xuất Button Bottom
          ElevatedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text(
              'ĐĂNG XUẤT',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF1F5F9),
              foregroundColor: const Color(0xFFEF4444),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  void _changeDailyGoal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Mục Tiêu Học Tập Hàng Ngày',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...['30 phút', '60 phút', '90 phút', '120 phút'].map((val) {
                final bool isSel = widget.dailyGoal == val;
                return ListTile(
                  title: Text(
                    val,
                    style: TextStyle(
                      fontWeight: isSel ? FontWeight.w900 : FontWeight.normal,
                    ),
                  ),
                  trailing: isSel
                      ? const Icon(Icons.check, color: Color(0xFF2563EB))
                      : null,
                  onTap: () {
                    widget.onDailyGoalChanged(val);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _changeVoiceSpeed(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tốc Độ Phát Âm',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...['Bình thường', 'Chậm'].map((val) {
                final bool isSel = widget.voiceSpeed == val;
                return ListTile(
                  title: Text(
                    val,
                    style: TextStyle(
                      fontWeight: isSel ? FontWeight.w900 : FontWeight.normal,
                    ),
                  ),
                  trailing: isSel
                      ? const Icon(Icons.check, color: Color(0xFF2563EB))
                      : null,
                  onTap: () {
                    widget.onVoiceSpeedChanged(val);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

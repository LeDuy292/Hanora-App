import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'services/dashboard_api.dart';
import 'services/leaderboard_api.dart';

class DashboardPage extends StatefulWidget {
  final String? userName;
  final VoidCallback? onLogout;
  final bool embedMode;
  const DashboardPage({
    super.key,
    this.userName,
    this.onLogout,
    this.embedMode = false,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;

  // Stats state
  int _streak = 0;
  int _xp = 0;
  int _level = 1;
  int _wordsSaved = 0;
  int _reviewToday = 0;

  // Daily Goal Timer state
  int _targetMinutes = 30;
  double _todayMins = 0.0;
  int _elapsedSeconds = 0;
  bool _isTimerRunning = true;
  Timer? _studyTimer;

  // Edit goal state
  bool _isEditingGoal = false;
  int _tempGoal = 90;

  // Active point in Growth Chart
  int? _activeChartIndex;

  // Leaderboard state
  late TabController _tabController;

  // Static mock data matching web
  int _nextLevelXp = 500;

  // Weekly achievements - cleared to avoid hardcoded mock data
  final List<Map<String, dynamic>> _achievements = [];

  // Mock growth chart study counts
  List<Map<String, dynamic>> _growthData = [];

  // Mock Leaderboard lists - cleared to avoid hardcoded mock data
  List<Map<String, dynamic>> _leaderboardUsers = [];

  // Active days this week for streak calendar
  List<bool> _activeDays = List.generate(7, (_) => false);

  IconData _getAchievementIcon(String? code) {
    switch (code) {
      case 'first_doc':
        return Icons.book_outlined;
      case 'streak_7':
        return Icons.local_fire_department_outlined;
      case 'vocab_100':
        return Icons.bookmark_added_outlined;
      case 'perfect_quiz':
        return Icons.emoji_events_outlined;
      default:
        return Icons.stars_outlined;
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final data = await DashboardApi.getDashboardInfo();
      if (!mounted) return;
      if (data != null) {
        setState(() {
          _streak = data['streak'] ?? 0;
          _xp = data['xp'] ?? 0;
          _level = data['level'] ?? 1;
          _wordsSaved = data['wordsSaved'] ?? 0;
          _reviewToday = data['reviewToday'] ?? 0;

          final dailyGoalObj = data['dailyGoal'];
          if (dailyGoalObj != null && dailyGoalObj is Map) {
            _targetMinutes = dailyGoalObj['target'] ?? 30;
            _todayMins = (dailyGoalObj['current'] ?? 0.0).toDouble();
          } else {
            _targetMinutes = 30;
            _todayMins = 0.0;
          }

          final growthChartList = data['growthChart'];
          if (growthChartList != null && growthChartList is List) {
            _growthData = growthChartList.map((e) {
              final m = Map<String, dynamic>.from(e);
              // Backend returns GrowthPointDto: { date: "yyyy-MM-dd", count: 1 }
              // UI expects day label (e.g. 'T2', 'T3', 'CN') and counts
              final dateStr = m['date'] ?? '';
              String dayLabel = '';
              if (dateStr.isNotEmpty) {
                try {
                  final dt = DateTime.parse(dateStr);
                  final weekday = dt.weekday;
                  final labels = {
                    1: 'T2',
                    2: 'T3',
                    3: 'T4',
                    4: 'T5',
                    5: 'T6',
                    6: 'T7',
                    7: 'CN',
                  };
                  dayLabel = labels[weekday] ?? '';
                } catch (_) {}
              }
              return {
                'day': dayLabel.isNotEmpty ? dayLabel : '?',
                'date': dateStr,
                'count': m['count'] ?? 0,
              };
            }).toList();
          } else {
            _growthData = [];
          }

          final activeDaysList = data['activeDaysThisWeek'];
          if (activeDaysList != null && activeDaysList is List) {
            // activeDaysThisWeek contains string dates. Let's map to Monday-Sunday booleans
            final today = DateTime.now();
            final startOfWeek = today.subtract(
              Duration(days: (today.weekday - 1)),
            );
            _activeDays = List.generate(7, (index) {
              final targetDayStr = startOfWeek
                  .add(Duration(days: index))
                  .toString()
                  .substring(0, 10);
              return activeDaysList.contains(targetDayStr);
            });
          } else {
            _activeDays = List.generate(7, (_) => false);
          }

          final achievementsList = data['achievements'];
          if (achievementsList != null && achievementsList is List) {
            _achievements.clear();
            for (var a in achievementsList) {
              final m = Map<String, dynamic>.from(a);
              _achievements.add({
                'code': m['code'],
                'name': m['name'],
                'description': m['description'],
                'xpReward': m['xpReward'] ?? 0,
                'progress': m['progress'] ?? 0,
                'target': m['target'] ?? 1,
                'unlocked': m['unlocked'] ?? false,
                'icon': _getAchievementIcon(m['code']),
              });
            }
          }
        });
      } else {
        setState(() {
          _streak = 0;
          _xp = 0;
          _level = 1;
          _wordsSaved = 0;
          _reviewToday = 0;
          _targetMinutes = 30;
          _todayMins = 0.0;
          _growthData = [];
          _activeDays = List.generate(7, (_) => false);
          _achievements.clear();
        });
      }

      // Fetch leaderboard
      try {
        final leaderboardData = await LeaderboardApi.getLeaderboard(
          period: 'weekly',
        );
        final top3 = leaderboardData['top3'] is List
            ? leaderboardData['top3'] as List
            : const [];
        final rankings = leaderboardData['rankings'] is List
            ? leaderboardData['rankings'] as List
            : const [];
        final rows = [...top3, ...rankings];
        if (mounted) {
          setState(() {
            _leaderboardUsers = rows.whereType<Map>().map((raw) {
              final u = Map<String, dynamic>.from(raw);
              return {
                'displayName':
                    u['displayName']?.toString() ??
                    u['username']?.toString() ??
                    'Học viên',
                'level': u['level'] ?? 1,
                'streak': u['streak'] ?? 0,
                'score': u['score'] ?? u['xp'] ?? 0,
                'rank': u['rank'] ?? 0,
                'isMe':
                    u['username']?.toString() == widget.userName ||
                    u['displayName']?.toString() == widget.userName,
              };
            }).toList();
          });
        }
      } catch (le) {
        debugPrint('Error loading leaderboard in dashboard: $le');
      }
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      if (!mounted) return;
      setState(() {
        _streak = 0;
        _xp = 0;
        _level = 1;
        _wordsSaved = 0;
        _reviewToday = 0;
        _targetMinutes = 30;
        _todayMins = 0.0;
        _growthData = [];
        _activeDays = List.generate(7, (_) => false);
        _achievements.clear();
        _leaderboardUsers = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _startTimer();
      }
    }
  }

  @override
  void dispose() {
    _stopTimer();
    _tabController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _studyTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;
        });
      }
    });
    setState(() {
      _isTimerRunning = true;
    });
  }

  void _stopTimer() {
    _studyTimer?.cancel();
    setState(() {
      _isTimerRunning = false;
    });
  }

  void _toggleTimer() {
    if (_isTimerRunning) {
      _stopTimer();
    } else {
      _startTimer();
    }
  }

  void _finishSession() async {
    _stopTimer();
    final double minutesAdded = _elapsedSeconds / 60;

    if (minutesAdded >= 1.0) {
      // Save locally first
      setState(() {
        _todayMins += minutesAdded;
        _xp += (minutesAdded * 5).round(); // 5 XP per minute
        _elapsedSeconds = 0;
      });

      // Show success msg
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '🎉 Tuyệt vời! Bạn đã ghi nhận thêm ${minutesAdded.toStringAsFixed(1)} phút học tập.',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF006C4A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      // Save to backend
      final res = await DashboardApi.logStudySession(minutesAdded);
      if (res != null && mounted) {
        setState(() {
          _xp = res['newTotalXp'] ?? _xp;
        });
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Phiên học kết thúc nhưng chưa đủ 1 phút để tích lũy.',
          ),
          backgroundColor: const Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      setState(() {
        _elapsedSeconds = 0;
      });
    }
    _startTimer();
  }

  String _formatTime(double totalSeconds) {
    final int hours = (totalSeconds / 3600).floor();
    final int minutes = ((totalSeconds % 3600) / 60).floor();
    final int seconds = (totalSeconds % 60).round();

    final String hrsStr = hours.toString().padLeft(2, '0');
    final String minsStr = minutes.toString().padLeft(2, '0');
    final String secsStr = seconds.toString().padLeft(2, '0');

    return '$hrsStr : $minsStr : $secsStr';
  }

  void _logout() {
    _stopTimer();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFDFBF7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Đăng xuất',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF5C2A25),
            ),
          ),
          content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi Hanora?'),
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
              onPressed: () {
                Navigator.pop(context); // close dialog
                if (widget.onLogout != null) {
                  widget.onLogout!();
                } else {
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAF382B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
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
    final double currentSessionMinutes = _isTimerRunning
        ? _elapsedSeconds / 60
        : 0;
    final double totalMinsToday = _todayMins + currentSessionMinutes;
    final int progressPercent = _targetMinutes > 0
        ? math.min(((totalMinsToday / _targetMinutes) * 100).round(), 100)
        : 0;

    final double levelProgressPercent = _nextLevelXp > 0
        ? ((_xp / _nextLevelXp) * 100).clamp(0.0, 100.0)
        : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      appBar: widget.embedMode
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              elevation: 0.5,
              scrolledUnderElevation: 0,
              title: Row(
                children: [
                  const Icon(
                    Icons.language,
                    color: Color(0xFF2563EB),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Inter',
                        letterSpacing: -0.5,
                      ),
                      children: [
                        TextSpan(
                          text: 'Hano',
                          style: TextStyle(color: Color(0xFF1E293B)),
                        ),
                        TextSpan(
                          text: 'ra',
                          style: TextStyle(color: Color(0xFF2563EB)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: Color(0xFF64748B),
                  ),
                  onPressed: _logout,
                  tooltip: 'Đăng xuất',
                ),
                const SizedBox(width: 8),
              ],
            ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. WELCOME & LEVEL PROGRESS CARD
                  _buildWelcomeCard(levelProgressPercent),
                  const SizedBox(height: 16),

                  // 2. HERO CONTINUE LEARNING CARD
                  _buildContinueLearningHeroCard(),
                  const SizedBox(height: 16),

                  // 3. QUICK ACTION CARDS GRID
                  _buildQuickActionGrid(),
                  const SizedBox(height: 16),

                  // 4. 2X2 STATS GRID
                  _buildStatsGrid(),
                  const SizedBox(height: 16),

                  // 5. MAIN DASHBOARD CONTENT GRID (Goal & Weekly Calendar)
                  _buildGoalAndTimerSection(progressPercent, totalMinsToday),
                  const SizedBox(height: 16),

                  // 6. WEEKLY STREAK CARD WITH MASCOT
                  _buildStreakMascotCard(),
                  const SizedBox(height: 16),

                  // 7. VOCABULARY GROWTH CHART
                  _buildGrowthChartSection(),
                  const SizedBox(height: 16),

                  // 8. LEADERBOARD & REWARDS
                  _buildLeaderboardSection(),
                  const SizedBox(height: 16),

                  // 9. TROPHY ROOM / ACHIEVEMENTS
                  _buildAchievementsSection(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  // Hero Continue Learning CTA Card
  Widget _buildContinueLearningHeroCard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_circle_fill, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'TIẾP TỤC HỌC TẬP',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Luyện tập Từ vựng SRS & Đọc hiểu',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$_reviewToday từ vựng đang chờ bạn ôn tập hôm nay',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        );
        final action = ElevatedButton(
          onPressed: () => DefaultTabController.of(context).animateTo(1),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF2563EB),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text(
            'Học ngay',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        );

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [content, const SizedBox(height: 14), action],
                )
              : Row(
                  children: [
                    Expanded(child: content),
                    const SizedBox(width: 12),
                    action,
                  ],
                ),
        );
      },
    );
  }

  // Quick Action Grid (Reader, Flashcards, Quiz, Pronunciation)
  Widget _buildQuickActionGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'KHÁM PHÁ CÔNG CỤ HỌC',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Color(0xFF64748B),
              letterSpacing: 1.0,
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 120,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildQuickActionCard(
              title: 'Smart Reader',
              subtitle: 'Đọc PDF & OCR chú thích',
              icon: Icons.picture_as_pdf_rounded,
              color: const Color(0xFF2563EB),
              bgColor: const Color(0xFFEFF6FF),
              onTap: () {
                Navigator.pushNamed(context, '/reader');
              },
            ),
            _buildQuickActionCard(
              title: 'Luyện Phát Âm',
              subtitle: 'Đánh giá AI giọng nói',
              icon: Icons.mic_rounded,
              color: const Color(0xFFF43F5E),
              bgColor: const Color(0xFFFFF1F2),
              onTap: () {
                Navigator.pushNamed(context, '/pronunciation');
              },
            ),
            _buildQuickActionCard(
              title: 'Kiểm tra AI',
              subtitle: 'Quiz đánh giá năng lực',
              icon: Icons.bolt_rounded,
              color: const Color(0xFF7C3AED),
              bgColor: const Color(0xFFF5F3FF),
              onTap: () {
                Navigator.pushNamed(context, '/quiz');
              },
            ),
            _buildQuickActionCard(
              title: 'Bảng Xếp Hạng',
              subtitle: 'Thứ hạng & XP học tập',
              icon: Icons.emoji_events_rounded,
              color: const Color(0xFFF59E0B),
              bgColor: const Color(0xFFFFFBEB),
              onTap: () {
                Navigator.pushNamed(context, '/leaderboard');
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Welcome banner with Level XP Progress Bar
  Widget _buildWelcomeCard(double levelProgressPercent) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BẢNG ĐIỀU KHIỂN HỌC TẬP',
            style: TextStyle(
              color: Color(0xFF2563EB),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Chào mừng trở lại, ${widget.userName ?? 'Học viên'}!',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Cấp độ hiện tại của bạn: Level $_level ($_xp XP). Duy trì thói quen học tập hàng ngày để mở khóa huy hiệu vinh danh.',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // XP Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Tiến trình lên Level ${_level + 1}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              Text(
                '$_xp / $_nextLevelXp XP',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2563EB),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 10,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (levelProgressPercent / 100).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF2563EB),
                        Color(0xFF0EA5E9),
                        Color(0xFF10B981),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Grid of 4 quick stats cards
  Widget _buildStatsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 76,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildStatItem(
              icon: Icons.local_fire_department_rounded,
              iconColor: const Color(0xFFF97316),
              bgColor: const Color(0xFFFFF7ED),
              label: 'Chuỗi học tập',
              value: '$_streak Ngày',
            ),
            _buildStatItem(
              icon: Icons.access_time_filled_rounded,
              iconColor: const Color(0xFF2563EB),
              bgColor: const Color(0xFFEFF6FF),
              label: 'Học hôm nay',
              value: '${_todayMins.round()} / $_targetMinutes p',
            ),
            _buildStatItem(
              icon: Icons.bookmark_rounded,
              iconColor: const Color(0xFF0EA5E9),
              bgColor: const Color(0xFFF0F9FF),
              label: 'Sổ tay từ vựng',
              value: '$_wordsSaved Từ đã lưu',
            ),
            _buildStatItem(
              icon: Icons.layers_rounded,
              iconColor: const Color(0xFFD97706),
              bgColor: const Color(0xFFFEF3C7),
              label: 'Cần ôn tập SRS',
              value: '$_reviewToday Từ đến hạn',
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF1E293B),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Daily Goal Circle Progress and Countdown Timer
  Widget _buildGoalAndTimerSection(int progressPercent, double totalMinsToday) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.track_changes_rounded,
                    color: Color(0xFF2563EB),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'MỤC TIÊU HÔM NAY',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isEditingGoal = !_isEditingGoal;
                  });
                },
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFEFF6FF),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _isEditingGoal ? 'Đóng' : 'Thay đổi',
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),

          if (_isEditingGoal) ...[
            const Text(
              'Chọn số phút học mỗi ngày',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 3.2,
              physics: const NeverScrollableScrollPhysics(),
              children: [30, 60, 90, 120].map((mins) {
                final bool isSelected = _tempGoal == mins;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _tempGoal = mins;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFF8FAFC),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF2563EB)
                            : const Color(0xFFE2E8F0),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$mins phút',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => setState(() => _isEditingGoal = false),
                  child: const Text(
                    'Hủy',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    final newGoal = _tempGoal;
                    setState(() {
                      _targetMinutes = newGoal;
                      _isEditingGoal = false;
                    });

                    await DashboardApi.updateDailyGoal(newGoal);

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Đã cập nhật mục tiêu mới: $newGoal phút/ngày.',
                        ),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: const Color(0xFF2563EB),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Lưu',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Progress circle and Timer Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Progress Circle Column
                Column(
                  children: [
                    const Text(
                      'TIẾN TRÌNH',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: CircularProgressIndicator(
                            value: progressPercent / 100,
                            strokeWidth: 8,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF2563EB),
                            ),
                          ),
                        ),
                        Text(
                          '$progressPercent%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${totalMinsToday.round()} / $_targetMinutes phút',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),

                // Vertical Divider
                Container(width: 1, height: 90, color: const Color(0xFFF1F5F9)),

                // Countdown Timer Column
                Column(
                  children: [
                    Text(
                      totalMinsToday >= _targetMinutes
                          ? "HOÀN THÀNH"
                          : "ĐẾM NGƯỢC",
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _formatTime(
                          math.max(0.0, (_targetMinutes - totalMinsToday) * 60),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Courier', // monospace-like look
                          color: Color(0xFF2563EB),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        // Play/Pause button
                        ElevatedButton.icon(
                          onPressed: _toggleTimer,
                          icon: Icon(
                            _isTimerRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 14,
                          ),
                          label: Text(
                            _isTimerRunning ? 'Tạm dừng' : 'Tiếp tục',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isTimerRunning
                                ? Colors.white
                                : const Color(0xFF2563EB),
                            foregroundColor: _isTimerRunning
                                ? const Color(0xFF475569)
                                : Colors.white,
                            side: _isTimerRunning
                                ? const BorderSide(color: Color(0xFFE2E8F0))
                                : BorderSide.none,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Finish Session button
                        OutlinedButton(
                          onPressed: _finishSession,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFAF382B),
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child: const Text('Ghi nhận'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              color: const Color(0xFFFAF8FF),
              alignment: Alignment.center,
              child: Text(
                totalMinsToday >= _targetMinutes
                    ? '🎉 Đã đạt mục tiêu ngày học hôm nay!'
                    : 'Còn ${math.max(0, (_targetMinutes - totalMinsToday).ceil())} phút học để đạt mục tiêu.',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: totalMinsToday >= _targetMinutes
                      ? const Color(0xFF006C4A)
                      : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Weekly Streak calendar with mascot
  Widget _buildStreakMascotCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0284C7), Color(0xFF2563EB), Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.all(Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x3D2563EB),
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CHUỖI NGÀY HỌC LIÊN TIẾP',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '$_streak',
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'NGÀY',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'LIÊN TIẾP',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Mascot Image or Fallback container
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                padding: const EdgeInsets.all(4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/StreakImage.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(
                          Icons.workspace_premium_rounded,
                          color: Colors.yellow,
                          size: 36,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Calendar week days
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TUẦN NÀY',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$_streak NGÀY',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (index) {
                    final List<String> dayLabels = [
                      'T2',
                      'T3',
                      'T4',
                      'T5',
                      'T6',
                      'T7',
                      'CN',
                    ];
                    final bool completed = _activeDays[index];
                    final int todayIndex = DateTime.now().weekday - 1;
                    final bool isToday = index == todayIndex;
                    final bool isPast = index < todayIndex;

                    Color circleColor;
                    Widget iconWidget;

                    if (completed) {
                      circleColor = Colors.white;
                      iconWidget = const Icon(
                        Icons.check,
                        color: Color(0xFF2563EB),
                        size: 16,
                      );
                    } else if (isPast) {
                      circleColor = Colors.red.withValues(alpha: 0.3);
                      iconWidget = const Icon(
                        Icons.close,
                        color: Color(0xFFFFC7C7),
                        size: 16,
                      );
                    } else if (isToday) {
                      circleColor = Colors.orange.withValues(alpha: 0.25);
                      iconWidget = const Icon(
                        Icons.local_fire_department_rounded,
                        color: Colors.orangeAccent,
                        size: 16,
                      );
                    } else {
                      circleColor = Colors.white.withValues(alpha: 0.05);
                      iconWidget = Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.white30,
                          shape: BoxShape.circle,
                        ),
                      );
                    }

                    return Column(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: circleColor,
                            shape: BoxShape.circle,
                            border: isToday
                                ? Border.all(color: Colors.white, width: 2)
                                : Border.all(color: Colors.white24),
                          ),
                          alignment: Alignment.center,
                          child: iconWidget,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dayLabels[index],
                          style: TextStyle(
                            color: isToday ? Colors.white : Colors.white70,
                            fontSize: 9,
                            fontWeight: isToday
                                ? FontWeight.w900
                                : FontWeight.bold,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Interactive Vocabulary Growth CustomPainter Chart
  Widget _buildGrowthChartSection() {
    if (_growthData.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: const Center(
          child: Text(
            'Chưa có dữ liệu tăng trưởng',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
        ),
      );
    }
    // Normalise count to float values between 0.0 and 1.0
    final List<double> counts = _growthData
        .map((d) => ((d['count'] ?? d['Count'] ?? 0) as num).toDouble())
        .toList();
    if (counts.isEmpty) {
      return const SizedBox.shrink();
    }
    final double maxVal = counts.reduce(math.max);
    final List<double> normalisedPoints = counts
        .map((c) => c / (maxVal > 0 ? maxVal : 1.0))
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.trending_up_rounded,
                    color: Color(0xFF2563EB),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'TĂNG TRƯỞNG TỪ VỰNG',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '7 NGÀY QUA',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 8),

          // Interactive painter area
          GestureDetector(
            onPanDown: (details) {
              final double width =
                  MediaQuery.of(context).size.width -
                  64; // horizontal screen margins
              final double step = width / 6;
              final double x = details.localPosition.dx;
              int index = (x / step).round();
              index = math.max(0, math.min(index, 6));
              setState(() {
                _activeChartIndex = index;
              });
            },
            onPanUpdate: (details) {
              final double width = MediaQuery.of(context).size.width - 64;
              final double step = width / 6;
              final double x = details.localPosition.dx;
              int index = (x / step).round();
              index = math.max(0, math.min(index, 6));
              setState(() {
                _activeChartIndex = index;
              });
            },
            onTapCancel: () => setState(() => _activeChartIndex = null),
            child: Stack(
              children: [
                SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: GrowthChartPainter(
                      dataPoints: normalisedPoints,
                      activeIndex: _activeChartIndex,
                    ),
                  ),
                ),
                // Tooltip indicator overlay
                if (_activeChartIndex != null) ...[
                  Positioned(
                    left:
                        ((MediaQuery.of(context).size.width - 64) / 6) *
                            _activeChartIndex! -
                        40,
                    top: 10,
                    child: Container(
                      width: 80,
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          Text(
                            '${_growthData[_activeChartIndex!]['day']} (${_growthData[_activeChartIndex!]['date']})',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '+${_growthData[_activeChartIndex!]['count']} từ',
                            style: const TextStyle(
                              color: Colors.yellow,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Day labels row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _growthData.map((d) {
              final int index = _growthData.indexOf(d);
              final bool isActive = _activeChartIndex == index;
              return SizedBox(
                width: 32,
                child: Text(
                  d['day'],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isActive ? FontWeight.w900 : FontWeight.bold,
                    color: isActive
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Leaderboard with Tabs and Personal Rank Card
  Widget _buildLeaderboardSection() {
    if (_leaderboardUsers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: const Center(
          child: Text(
            'Chưa có thông tin bảng xếp hạng',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: const [
              Icon(Icons.emoji_events_rounded, color: Colors.yellow, size: 20),
              SizedBox(width: 8),
              Text(
                'BẢNG XẾP HẠNG NGƯỜI HỌC',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Xếp hạng tuần này dựa theo điểm kinh nghiệm (XP)',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),

          // Tab selectors
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: const Color(0xFF2563EB),
            unselectedLabelColor: const Color(0xFF64748B),
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            indicatorColor: const Color(0xFF2563EB),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            tabs: const [
              Tab(text: 'Hôm nay'),
              Tab(text: 'Tuần này'),
              Tab(text: 'Tháng này'),
              Tab(text: 'Tất cả'),
            ],
          ),
          const SizedBox(height: 12),

          // Ranks List
          ListView.separated(
            itemCount: _leaderboardUsers.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final user = _leaderboardUsers[index];
              final bool isMe = user['isMe'];
              final int rank = user['rank'];

              Widget rankBadge;
              if (rank == 1) {
                rankBadge = const Text('🥇', style: TextStyle(fontSize: 18));
              } else if (rank == 2) {
                rankBadge = const Text('🥈', style: TextStyle(fontSize: 18));
              } else if (rank == 3) {
                rankBadge = const Text('🥉', style: TextStyle(fontSize: 18));
              } else {
                rankBadge = Text(
                  '#$rank',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF94A3B8),
                  ),
                );
              }

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFEFF6FF) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isMe
                        ? const Color(0xFFBFDBFE)
                        : const Color(0xFFF1F5F9),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 24, child: Center(child: rankBadge)),
                    const SizedBox(width: 8),
                    // Avatar initials
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: isMe
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFF1F5F9),
                      child: Text(
                        (user['displayName'] ?? user['username'] ?? 'H')
                            .toString()
                            .substring(0, 1),
                        style: TextStyle(
                          color: isMe
                              ? const Color(0xFF1E40AF)
                              : const Color(0xFF475569),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                user['displayName'] ??
                                    user['username'] ??
                                    'Học viên',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isMe
                                      ? const Color(0xFF1E40AF)
                                      : const Color(0xFF1E293B),
                                ),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2563EB),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'BẠN',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Lvl ${user['level']}',
                                  style: const TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.local_fire_department_rounded,
                                color: Colors.orange,
                                size: 10,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${user['streak']} ngày',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${user['score'].toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')} XP',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Weekly Rewards Subcard on dark slate
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: Colors.yellow,
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'GIẢI THƯỞNG TUẦN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Cộng tự động vào tài khoản lúc 00:00 thứ Hai hàng tuần.',
                  style: TextStyle(color: Colors.white60, fontSize: 10),
                ),
                const Divider(height: 20, color: Colors.white24),
                _buildRewardRow('🥇 Top 1', '+1,000 XP', Colors.yellow),
                const SizedBox(height: 8),
                _buildRewardRow('🥈 Top 2', '+700 XP', Colors.white70),
                const SizedBox(height: 8),
                _buildRewardRow('🥉 Top 3', '+500 XP', Colors.orange),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardRow(String title, String reward, Color textAccent) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          reward,
          style: TextStyle(
            color: textAccent,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  // Trophy Room / Achievements
  Widget _buildAchievementsSection() {
    if (_achievements.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: const Center(
          child: Text(
            'Chưa có danh hiệu nào',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
        ),
      );
    }
    final int unlockedCount = _achievements
        .filter((a) => a['unlocked'] == true)
        .length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.military_tech_rounded,
                    color: Colors.amber,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'PHÒNG DANH HIỆU',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  border: Border.all(color: const Color(0xFFFEF3C7)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$unlockedCount / ${_achievements.length} Đạt được',
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Huy hiệu vinh danh cá nhân và cột mốc học tập',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),

          // Grid list of achievements
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 120,
            children: _achievements.map((achievement) {
              final bool unlocked = achievement['unlocked'];
              final IconData icon = achievement['icon'];

              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: unlocked ? Colors.white : const Color(0xFFFAF8FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: unlocked
                        ? const Color(0xFFE2E8F0)
                        : const Color(0xFFE2E8F0).withValues(alpha: 0.5),
                  ),
                  boxShadow: unlocked
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.01),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Opacity(
                  opacity: unlocked ? 1.0 : 0.6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: unlocked
                                  ? const Color(0xFFEFF6FF)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              icon,
                              size: 16,
                              color: unlocked
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          Text(
                            unlocked ? 'Đạt' : 'Khóa',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: unlocked
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        achievement['name'],
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E293B),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        achievement['description'],
                        style: const TextStyle(
                          fontSize: 8,
                          color: Color(0xFF64748B),
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '+${achievement['xpReward']} XP',
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          Text(
                            '${achievement['progress']}/${achievement['target']}',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: unlocked
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// Custom Painter for curved study vocabulary growth chart
class GrowthChartPainter extends CustomPainter {
  final List<double> dataPoints;
  final int? activeIndex;

  GrowthChartPainter({required this.dataPoints, this.activeIndex});

  @override
  void paint(Canvas canvas, Size size) {
    if (dataPoints.isEmpty) return;

    final double width = size.width;
    final double height = size.height;

    final Paint linePaint = Paint()
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final Paint fillPaint = Paint()..style = PaintingStyle.fill;

    // Linear gradient for line stroke
    final Rect lineBounds = Offset.zero & size;
    linePaint.shader = const LinearGradient(
      colors: [Color(0xFF2563EB), Color(0xFF8B5CF6)],
    ).createShader(lineBounds);

    // Grid painting
    final Paint gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1.0;

    // Grid lines (3 horizontal dashed levels)
    canvas.drawLine(
      Offset(0, height * 0.15),
      Offset(width, height * 0.15),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, height * 0.5),
      Offset(width, height * 0.5),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, height * 0.85),
      Offset(width, height * 0.85),
      gridPaint,
    );

    final double stepX = width / 6;
    final double graphBottom = height * 0.85;
    final double graphTop = height * 0.15;
    final double graphHeight = graphBottom - graphTop;

    final List<Offset> points = [];
    for (int i = 0; i < dataPoints.length; i++) {
      final double x = i * stepX;
      final double y = graphBottom - (dataPoints[i] * graphHeight);
      points.add(Offset(x, y));
    }

    // Active vertical guide line
    if (activeIndex != null && activeIndex! < points.length) {
      final Paint activeLinePaint = Paint()
        ..color = const Color(0xFF3B82F6).withValues(alpha: 0.3)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(points[activeIndex!].dx, graphTop - 10),
        Offset(points[activeIndex!].dx, graphBottom),
        activeLinePaint,
      );
    }

    // Draw curved path
    final Path path = Path();
    path.moveTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final Offset p0 = points[i];
      final Offset p1 = points[i + 1];
      final double controlX = p0.dx + (p1.dx - p0.dx) * 0.5;

      path.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
    }

    // Fill Shader under the line
    final Path fillPath = Path.from(path);
    fillPath.lineTo(points.last.dx, graphBottom);
    fillPath.lineTo(points.first.dx, graphBottom);
    fillPath.close();

    fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF2563EB).withValues(alpha: 0.18),
        const Color(0xFF2563EB).withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromLTRB(0, graphTop, width, graphBottom));

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    // Draw dots at points
    for (int i = 0; i < points.length; i++) {
      final bool isActive = activeIndex == i;
      final double dotRadius = isActive ? 5.5 : 4.0;

      final Paint dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;

      final Paint borderPaint = Paint()
        ..color = isActive
            ? const Color(0xFF2563EB)
            : const Color(0xFF3B82F6).withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      canvas.drawCircle(points[i], dotRadius, dotPaint);
      canvas.drawCircle(points[i], dotRadius, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant GrowthChartPainter oldDelegate) {
    return oldDelegate.dataPoints != dataPoints ||
        oldDelegate.activeIndex != activeIndex;
  }
}

// Simple extension helper for lists
extension ListFilter<E> on List<E> {
  List<E> filter(bool Function(E element) test) {
    final List<E> result = [];
    for (final element in this) {
      if (test(element)) {
        result.add(element);
      }
    }
    return result;
  }
}

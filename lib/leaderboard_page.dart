import 'package:flutter/material.dart';
import 'services/leaderboard_api.dart';

class LeaderboardPage extends StatefulWidget {
  final String userName;
  const LeaderboardPage({super.key, required this.userName});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _QuizUser {
  final String name;
  final int score;
  final int rank;
  final String secondaryValue;

  _QuizUser({
    required this.name,
    required this.score,
    required this.rank,
    required this.secondaryValue,
  });
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  String _activePeriod = 'weekly'; // 'global', 'weekly', 'monthly'
  String _activeCriteria =
      'default'; // 'default' (XP), 'vocabulary', 'practice', 'reading', 'pronunciation'
  bool _isLoading = false;
  List<_QuizUser> _users = [];
  _QuizUser? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final data = await LeaderboardApi.getLeaderboard(
        period: _activePeriod,
        criteria: _activeCriteria,
      );
      if (!mounted) return;
      final top3 = data['top3'] is List ? data['top3'] as List : const [];
      final rankings = data['rankings'] is List
          ? data['rankings'] as List
          : const [];
      final allRows = [...top3, ...rankings];
      final parsedUsers =
          allRows
              .whereType<Map>()
              .map((row) => _parseUser(Map<String, dynamic>.from(row)))
              .toList()
            ..sort((a, b) => a.rank.compareTo(b.rank));
      final currentData = data['currentUser'];
      setState(() {
        _users = parsedUsers;
        _currentUser = currentData is Map
            ? _parseUser(Map<String, dynamic>.from(currentData))
            : null;
      });
    } catch (e) {
      debugPrint('Error loading leaderboard: $e');
      if (!mounted) return;
      setState(() {
        _users = [];
        _currentUser = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không tải được bảng xếp hạng: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  _QuizUser _parseUser(Map<String, dynamic> user) {
    final scoreValue = user['score'] ?? user['Score'] ?? user['xp'] ?? 0;
    final rankValue = user['rank'] ?? user['Rank'] ?? 0;
    final secondary = user['secondaryValue'] ?? user['SecondaryValue'];
    return _QuizUser(
      name:
          (user['displayName'] ??
                  user['DisplayName'] ??
                  user['username'] ??
                  user['Username'] ??
                  'Học viên')
              .toString(),
      score: scoreValue is num
          ? scoreValue.round()
          : double.tryParse(scoreValue.toString())?.round() ?? 0,
      rank: rankValue is num
          ? rankValue.toInt()
          : int.tryParse(rankValue.toString()) ?? 0,
      secondaryValue: secondary?.toString() ?? '${user['xp'] ?? 0} XP',
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<_QuizUser> activeList = _users;

    final _QuizUser rank1 = activeList.isNotEmpty
        ? activeList.firstWhere((u) => u.rank == 1, orElse: () => activeList[0])
        : _QuizUser(name: '-', score: 0, rank: 1, secondaryValue: '');
    final _QuizUser? rank2 = activeList.length > 1
        ? activeList.firstWhere((u) => u.rank == 2, orElse: () => activeList[1])
        : null;
    final _QuizUser? rank3 = activeList.length > 2
        ? activeList.firstWhere((u) => u.rank == 3, orElse: () => activeList[2])
        : null;

    final otherRankings = activeList.length > 3
        ? activeList.where((u) => u.rank > 3).toList()
        : <_QuizUser>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Bảng xếp hạng',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Color(0xFF1E293B)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. BANNER & PERSONAL CARD
            _buildPersonalRankCard(),
            const SizedBox(height: 20),

            // 2. PERIOD & CRITERIA FILTERS BAR
            _buildFiltersBar(),
            const SizedBox(height: 24),

            // 3. PODIUM (TOP 3 VISUALS)
            _buildPodium(rank1, rank2, rank3),
            const SizedBox(height: 24),

            // 4. RANK LIST
            const Text(
              'XẾP HẠNG KHÁC',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFF64748B),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: otherRankings.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final user = otherRankings[index];
                final bool isCurrentUser =
                    user.name == 'Học viên Hanora' ||
                    user.name.contains(widget.userName);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isCurrentUser
                        ? const Color(0xFFEFF6FF)
                        : Colors.white,
                    border: Border.all(
                      color: isCurrentUser
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFE2E8F0),
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      // Rank position number
                      SizedBox(
                        width: 32,
                        child: Text(
                          '#${user.rank}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: isCurrentUser
                                ? const Color(0xFF2563EB)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),

                      // Avatar placeholder
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: isCurrentUser
                            ? const Color(0xFF2563EB)
                            : const Color(0xFFF1F5F9),
                        child: Text(
                          user.name.substring(0, 1),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isCurrentUser
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // User name & metrics detail
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isCurrentUser
                                    ? const Color(0xFF1E3A8A)
                                    : const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.secondaryValue,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Score badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrentUser
                              ? const Color(0xFF2563EB)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${user.score} XP',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isCurrentUser
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Banner Personal Rank display
  Widget _buildPersonalRankCard() {
    final currentUser =
        _currentUser ??
        _QuizUser(name: widget.userName, score: 0, rank: 0, secondaryValue: '');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'BẢNG XẾP HẠNG NGƯỜI HỌC',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Đua Top Luyện Tập',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Cạnh tranh lành mạnh, nhận điểm thưởng hàng tuần.',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Integrated Personal Rank
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                const Text(
                  'THỨ HẠNG',
                  style: TextStyle(
                    fontSize: 8,
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  currentUser.rank > 0 ? '#${currentUser.rank}' : '--',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber,
                  ),
                ),
                Text(
                  '${currentUser.score} XP',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Filters selector bar
  Widget _buildFiltersBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Period tabs global/weekly/monthly
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _buildPeriodTab('global', 'Tất cả'),
              _buildPeriodTab('weekly', 'Hàng tuần'),
              _buildPeriodTab('monthly', 'Hàng tháng'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Criteria Filters list
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildCriteriaChip('default', 'Tổng Điểm', Icons.stars_rounded),
              const SizedBox(width: 8),
              _buildCriteriaChip('vocabulary', 'Từ Vựng', Icons.book_rounded),
              const SizedBox(width: 8),
              _buildCriteriaChip('practice', 'Luyện Tập', Icons.layers_rounded),
              const SizedBox(width: 8),
              _buildCriteriaChip(
                'reading',
                'Đọc Dịch',
                Icons.menu_book_rounded,
              ),
              const SizedBox(width: 8),
              _buildCriteriaChip('pronunciation', 'Phát Âm', Icons.mic_rounded),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodTab(String id, String label) {
    final bool isSel = _activePeriod == id;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _activePeriod = id);
          _loadLeaderboard();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSel ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSel
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isSel ? const Color(0xFF2563EB) : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCriteriaChip(String id, String label, IconData icon) {
    final bool isSel = _activeCriteria == id;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 12,
        color: isSel ? const Color(0xFF2563EB) : const Color(0xFF64748B),
      ),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      selected: isSel,
      onSelected: (selected) {
        if (selected) {
          setState(() => _activeCriteria = id);
          _loadLeaderboard();
        }
      },
      selectedColor: const Color(0xFFEFF6FF),
      labelStyle: TextStyle(
        color: isSel ? const Color(0xFF2563EB) : const Color(0xFF64748B),
        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSel ? const Color(0xFFEFF6FF) : const Color(0xFFE2E8F0),
        ),
      ),
    );
  }

  // Top 3 Podium Area
  Widget _buildPodium(_QuizUser? rank1, _QuizUser? rank2, _QuizUser? rank3) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        // Rank 2 (Silver/Left)
        if (rank2 != null)
          Expanded(
            child: _buildPodiumColumn(
              user: rank2,
              podiumRank: 2,
              height: 110,
              gradient: const LinearGradient(
                colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
              ),
              textColor: const Color(0xFF475569),
            ),
          ),
        const SizedBox(width: 8),

        // Rank 1 (Gold/Center)
        if (rank1 != null)
          Expanded(
            child: _buildPodiumColumn(
              user: rank1,
              podiumRank: 1,
              height: 140,
              gradient: const LinearGradient(
                colors: [Color(0xFFFCD34D), Color(0xFFF59E0B)],
              ),
              textColor: const Color(0xFF78350F),
            ),
          ),
        const SizedBox(width: 8),

        // Rank 3 (Bronze/Right)
        if (rank3 != null)
          Expanded(
            child: _buildPodiumColumn(
              user: rank3,
              podiumRank: 3,
              height: 90,
              gradient: const LinearGradient(
                colors: [Color(0xFFFCA5A5), Color(0xFFEF4444)],
              ),
              textColor: const Color(0xFF7F1D1D),
            ),
          ),
      ],
    );
  }

  Widget _buildPodiumColumn({
    required _QuizUser user,
    required int podiumRank,
    required double height,
    required Gradient gradient,
    required Color textColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Avatar stack
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: CircleAvatar(
                radius: podiumRank == 1 ? 28 : 24,
                backgroundColor: const Color(0xFFEEF2FF),
                child: Text(
                  user.name.isNotEmpty ? user.name.substring(0, 1) : 'H',
                  style: TextStyle(
                    fontSize: podiumRank == 1 ? 20 : 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF4F46E5),
                  ),
                ),
              ),
            ),
            // Tiny crown or rank badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                '#$podiumRank',
                style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // User name
        Text(
          user.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 4),

        // Score display
        Text(
          '${user.score} XP',
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),

        // Visual podium block
        Container(
          height: height,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          alignment: Alignment.center,
          child: Text(
            '$podiumRank',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}

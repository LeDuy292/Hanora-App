import 'package:flutter/material.dart';
import 'services/admin_api.dart';
import 'utils.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  Map<String, dynamic> _overviewData = {
    'totalUsers': 0,
    'revenue': 0,
    'activeSessions': 0,
    'newUsersToday': 0,
  };
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _translations = [];
  List<Map<String, dynamic>> _searchStats = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }

  Future<void> _loadAdminData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final overview = await AdminApi.getOverview();
      final users = await AdminApi.getUsers();
      if (overview != null) {
        setState(() {
          _overviewData = {
  'totalUsers': safeInt(overview['totalUsers']),
  'revenue': safeInt(overview['revenue']),
  'activeSessions': safeInt(overview['activeSessions']),
  'newUsersToday': safeInt(overview['newUsersToday']),
};
        });
      }
      setState(() {
        _users = List<Map<String, dynamic>>.from(users.map((u) => {
          'id': u['id']?.toString() ?? '',
          'name': u['displayName']?.toString() ?? u['username']?.toString() ?? 'Học viên',
          'email': u['email']?.toString() ?? '',
          'role': u['role']?.toString() ?? 'User',
          'status': u['status']?.toString() ?? 'Active',
          'joined': u['createdAt'] != null ? u['createdAt'].toString().substring(0, 10) : '',
        }));
      });
    } catch (e) {
      debugPrint('Error loading admin data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatMoney(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')} ₫';
  }

  void _toggleUserStatus(int index) async {
    final user = _users[index];
    final String nextStatus = user['status'] == 'Active' ? 'Locked' : 'Active';
    
    setState(() {
      _users[index]['status'] = nextStatus;
    });
    
    try {
      final userId = int.tryParse(user['id']) ?? 0;
      await AdminApi.updateUser(userId, {'status': nextStatus});
    } catch (e) {
      debugPrint('Error updating user status: $e');
    }
    
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã cập nhật trạng thái của ${user['name']}')));
  }

  void _updateTranslationStatus(int index, String status) {
    setState(() {
      _translations[index]['status'] = status;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã đánh dấu là $status')));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFF005BAC), // Navy Blue for Admin
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('Admin Dashboard', style: TextStyle(fontWeight: FontWeight.w900)),
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Colors.white,
            indicatorWeight: 4,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: 'Tổng quan'),
              Tab(text: 'Doanh thu'),
              Tab(text: 'Người dùng'),
              Tab(text: 'Tìm kiếm'),
              Tab(text: 'Duyệt OCR'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildOverviewTab(),
            _buildRevenueTab(),
            _buildUsersTab(),
            _buildSearchStatsTab(),
            _buildTranslationsTab(),
          ],
        ),
      ),
    );
  }

  // 1. Overview Tab
  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildMetricCard('Người dùng', '${_overviewData['totalUsers']}', Icons.group_rounded, Colors.blue)),
              const SizedBox(width: 16),
              Expanded(child: _buildMetricCard('Doanh thu tháng', _formatMoney(_overviewData['revenue']), Icons.account_balance_wallet_rounded, Colors.teal)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildMetricCard('Online hiện tại', '${_overviewData['activeSessions']}', Icons.bolt_rounded, Colors.amber)),
              const SizedBox(width: 16),
              Expanded(child: _buildMetricCard('Đăng ký h.nay', '+${_overviewData['newUsersToday']}', Icons.person_add_rounded, Colors.indigo)),
            ],
          ),
          const SizedBox(height: 24),
          // Simple Bar Chart Placeholder
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tăng trưởng người dùng 7 ngày qua', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: CustomPaint(
                    size: const Size(double.infinity, 200),
                    painter: _SimpleBarChartPainter(),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color[50], borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color[600]),
          ),
          const SizedBox(height: 16),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  // 2. Revenue Tab
  Widget _buildRevenueTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.account_balance_wallet_rounded, size: 64, color: Color(0xFF94A3B8)),
          const SizedBox(height: 16),
          const Text('Báo cáo Doanh thu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          Text('Tổng doanh thu: ${_formatMoney(_overviewData['revenue'])}', style: const TextStyle(fontSize: 16, color: Color(0xFF005BAC), fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          const Text('Chi tiết giao dịch sẽ hiển thị ở đây trong tương lai.', style: TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  // 3. Users Tab
  Widget _buildUsersTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _users.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final user = _users[index];
        final isActive = user['status'] == 'Active';
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE2E8F0),
                child: Text(user['name'][0], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    Text(user['email'], style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildBadge(user['role'], user['role'] == 'Admin' ? Colors.blue : Colors.grey),
                        const SizedBox(width: 8),
                        _buildBadge(user['status'], isActive ? Colors.teal : Colors.red),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _toggleUserStatus(index),
                icon: Icon(isActive ? Icons.lock_open_rounded : Icons.lock_rounded, color: isActive ? const Color(0xFF10B981) : const Color(0xFFF43F5E)),
                tooltip: isActive ? 'Khóa tài khoản' : 'Mở khóa',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBadge(String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color[50], borderRadius: BorderRadius.circular(8), border: Border.all(color: color[200]!)),
      child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color[700])),
    );
  }

  // 4. Search Stats Tab
  Widget _buildSearchStatsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _searchStats.length,
      separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
      itemBuilder: (context, index) {
        final stat = _searchStats[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          tileColor: Colors.white,
          shape: index == 0 
            ? const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))) 
            : index == _searchStats.length - 1 
              ? const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))) 
              : null,
          leading: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: index < 3 ? const Color(0xFFFEF3C7) : const Color(0xFFF1F5F9), shape: BoxShape.circle),
            child: Text('#${index + 1}', style: TextStyle(fontWeight: FontWeight.bold, color: index < 3 ? const Color(0xFFD97706) : const Color(0xFF64748B))),
          ),
          title: Text(stat['term'], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          trailing: Text('${stat['count']} lượt', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
        );
      },
    );
  }

  // 5. Translations Tab
  Widget _buildTranslationsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _translations.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final trans = _translations[index];
        final isPending = trans['status'] == 'Pending';
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Bởi: ${trans['user']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  _buildBadge(trans['status'], trans['status'] == 'Approved' ? Colors.teal : (trans['status'] == 'Rejected' ? Colors.red : Colors.amber)),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Câu gốc (OCR)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
              Text(trans['original'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
              Text(trans['pinyin'], style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF64748B))),
              const SizedBox(height: 12),
              const Text('Bản dịch người dùng', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
                child: Text(trans['userTranslation'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
              ),
              if (isPending) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _updateTranslationStatus(index, 'Rejected'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFF43F5E),
                          side: const BorderSide(color: Color(0xFFF43F5E)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Từ chối'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _updateTranslationStatus(index, 'Approved'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Duyệt'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// Simple Bar Chart Painter for Overview Tab
class _SimpleBarChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = const Color(0xFFE2E8F0)..style = PaintingStyle.fill;
    final Paint activePaint = Paint()..color = const Color(0xFF005BAC)..style = PaintingStyle.fill;
    
    final List<double> values = [0.4, 0.6, 0.5, 0.8, 0.7, 0.9, 1.0]; // mock ratios
    final double barWidth = (size.width / values.length) * 0.6;
    final double spacing = (size.width / values.length) * 0.4;
    
    for (int i = 0; i < values.length; i++) {
      final double x = i * (barWidth + spacing) + spacing / 2;
      
      // Draw background bar
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, 0, barWidth, size.height), const Radius.circular(6)),
        paint,
      );
      
      // Draw value bar
      final double barHeight = size.height * values[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - barHeight, barWidth, barHeight), const Radius.circular(6)),
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

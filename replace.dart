import 'dart:io';

void main() {
  final file = File('lib/main_navigation_screen.dart');
  final content = file.readAsStringSync();
  final marker = '// 3. PROFILE TAB (HỒ SƠ)';
  final index = content.indexOf(marker);

  if (index != -1) {
    final newContent = content.substring(0, index) + '''// 3. PROFILE TAB (HỒ SƠ)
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
    final TextEditingController nameCtrl = TextEditingController(text: widget.userName);
    final TextEditingController emailCtrl = TextEditingController(text: 'hanora@example.com');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: widget.isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Chỉnh sửa thông tin',
            style: TextStyle(fontWeight: FontWeight.w900, color: widget.isDarkMode ? Colors.white : const Color(0xFF1E293B)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: widget.isDarkMode ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  labelText: 'Họ và tên',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon: const Icon(Icons.person_rounded, color: Color(0xFF64748B)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: widget.isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailCtrl,
                style: TextStyle(color: widget.isDarkMode ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  labelText: 'Địa chỉ Email',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon: const Icon(Icons.email_rounded, color: Color(0xFF64748B)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: widget.isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Lưu thay đổi', style: TextStyle(fontWeight: FontWeight.bold)),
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
          backgroundColor: widget.isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Đổi mật khẩu',
            style: TextStyle(fontWeight: FontWeight.w900, color: widget.isDarkMode ? Colors.white : const Color(0xFF1E293B)),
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
              child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessToast('Đổi mật khẩu thành công! 🔐');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Cập nhật', style: TextStyle(fontWeight: FontWeight.bold)),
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
        prefixIcon: const Icon(Icons.lock_rounded, color: Color(0xFF64748B), size: 20),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: widget.isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB))),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  void _showDataManagementDialog(String title, String contentText, String confirmText, Color confirmColor, IconData icon) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: widget.isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(icon, color: confirmColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w900, color: widget.isDarkMode ? Colors.white : const Color(0xFF1E293B)),
                ),
              ),
            ],
          ),
          content: Text(contentText, style: TextStyle(color: widget.isDarkMode ? Colors.white70 : const Color(0xFF475569))),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessToast('\$title thành công.');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: confirmColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(confirmText, style: const TextStyle(fontWeight: FontWeight.bold)),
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
            Expanded(child: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold))),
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
    final Color cardBg = widget.isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final Color textColor = widget.isDarkMode ? Colors.white : const Color(0xFF1E293B);
    final Color dividerColor = widget.isDarkMode ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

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
              border: Border.all(color: widget.isDarkMode ? Colors.transparent : const Color(0xFFF1F5F9)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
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
                        widget.userName.isNotEmpty ? widget.userName.substring(0, 1) : 'H',
                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Color(0xFF2563EB)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.userName,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor),
                ),
                const SizedBox(height: 4),
                const Text(
                  'hanora@example.com',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.workspace_premium_rounded, color: Color(0xFFF59E0B), size: 14),
                      const SizedBox(width: 6),
                      const Text(
                        'Hanora Premium - HSK 4',
                        style: TextStyle(color: Color(0xFFD97706), fontSize: 11, fontWeight: FontWeight.bold),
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
              border: Border.all(color: widget.isDarkMode ? Colors.transparent : const Color(0xFFF1F5F9)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Tổng XP', '1,050', Colors.blue),
                _buildStatItem('Streak', '5 Ngày', Colors.orange),
                _buildStatItem('Từ đã lưu', '142 Từ', Colors.teal),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // TÀI KHOẢN Header
          Text(
            'TÀI KHOẢN',
            style: TextStyle(color: widget.isDarkMode ? Colors.white60 : const Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0),
          ),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: widget.isDarkMode ? Colors.transparent : const Color(0xFFF1F5F9)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: textColor),
                  title: Text('Chỉnh sửa thông tin', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                  onTap: _showEditProfileDialog,
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.lock_outline_rounded, color: textColor),
                  title: Text('Đổi mật khẩu', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                  onTap: _showChangePasswordDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // THIẾT LẬP CÁ NHÂN Header
          Text(
            'THIẾT LẬP CÁ NHÂN',
            style: TextStyle(color: widget.isDarkMode ? Colors.white60 : const Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0),
          ),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: widget.isDarkMode ? Colors.transparent : const Color(0xFFF1F5F9)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.dark_mode_rounded, color: textColor),
                  title: Text('Chế độ tối (Dark Mode)', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                  trailing: Switch(
                    value: widget.isDarkMode,
                    onChanged: widget.onDarkModeChanged,
                    activeThumbColor: const Color(0xFF10B981),
                  ),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.track_changes_rounded, color: textColor),
                  title: Text('Mục tiêu hàng ngày', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.dailyGoal, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.bold)),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                    ],
                  ),
                  onTap: () => _changeDailyGoal(context),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.volume_up_rounded, color: textColor),
                  title: Text('Tốc độ phát âm', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.voiceSpeed, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.bold)),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                    ],
                  ),
                  onTap: () => _changeVoiceSpeed(context),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: Icon(Icons.language_rounded, color: textColor),
                  title: Text('Ngôn ngữ giao diện', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Tiếng Việt', style: TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.bold)),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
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
            style: TextStyle(color: widget.isDarkMode ? Colors.white60 : const Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0),
          ),
          const SizedBox(height: 8),
          
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: widget.isDarkMode ? Colors.transparent : const Color(0xFFF1F5F9)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded, color: Color(0xFFF59E0B)),
                  title: const Text('Xóa lịch sử học tập', style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold, fontSize: 14)),
                  onTap: () => _showDataManagementDialog('Xóa lịch sử', 'Toàn bộ tiến độ học tập và XP sẽ bị thiết lập lại. Sổ tay từ vựng của bạn vẫn được giữ nguyên.', 'Xóa dữ liệu', const Color(0xFFF59E0B), Icons.warning_rounded),
                ),
                Divider(height: 1, indent: 56, color: dividerColor),
                ListTile(
                  leading: const Icon(Icons.person_remove_rounded, color: Color(0xFFEF4444)),
                  title: const Text('Xóa tài khoản', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 14)),
                  onTap: () => _showDataManagementDialog('Xóa tài khoản', 'Tất cả dữ liệu cá nhân, từ vựng, tài liệu của bạn sẽ bị xóa vĩnh viễn và không thể khôi phục.', 'Xóa vĩnh viễn', const Color(0xFFEF4444), Icons.delete_forever_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Đăng xuất Button Bottom
          ElevatedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('ĐĂNG XUẤT', style: TextStyle(fontWeight: FontWeight.w900)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF1F5F9),
              foregroundColor: const Color(0xFFEF4444),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color),
        ),
      ],
    );
  }

  void _changeDailyGoal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Mục Tiêu Học Tập Hàng Ngày',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...['30 phút', '60 phút', '90 phút', '120 phút'].map((val) {
                final bool isSel = widget.dailyGoal == val;
                return ListTile(
                  title: Text(val, style: TextStyle(fontWeight: isSel ? FontWeight.w900 : FontWeight.normal)),
                  trailing: isSel ? const Icon(Icons.check, color: Color(0xFF2563EB)) : null,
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tốc Độ Phát Âm',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...['Bình thường', 'Chậm'].map((val) {
                final bool isSel = widget.voiceSpeed == val;
                return ListTile(
                  title: Text(val, style: TextStyle(fontWeight: isSel ? FontWeight.w900 : FontWeight.normal)),
                  trailing: isSel ? const Icon(Icons.check, color: Color(0xFF2563EB)) : null,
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
''';
    file.writeAsStringSync(newContent);
  }
}

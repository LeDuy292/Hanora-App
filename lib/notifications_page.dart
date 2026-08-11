import 'package:flutter/material.dart';

import 'services/notification_api.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await NotificationApi.getNotifications();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (_isRead(item)) return;
    try {
      await NotificationApi.markAsRead(item['id']);
      if (!mounted) return;
      setState(() {
        item['isRead'] = true;
        item['IsRead'] = true;
      });
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await NotificationApi.markAllAsRead();
      if (!mounted) return;
      setState(() {
        for (final item in _items) {
          item['isRead'] = true;
          item['IsRead'] = true;
        }
      });
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  bool _isRead(Map<String, dynamic> item) =>
      item['isRead'] == true || item['IsRead'] == true;

  String _value(Map<String, dynamic> item, String lower, String upper) =>
      (item[lower] ?? item[upper] ?? '').toString();

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Thông báo'),
        backgroundColor: Colors.white,
        actions: [
          if (_items.any((item) => !_isRead(item)))
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Đọc tất cả'),
            ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 160),
          const Icon(Icons.cloud_off_rounded, size: 52, color: Colors.grey),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 12),
          Center(
            child: FilledButton(onPressed: _load, child: const Text('Thử lại')),
          ),
        ],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 180),
          Icon(Icons.notifications_none_rounded, size: 56, color: Colors.grey),
          SizedBox(height: 12),
          Text('Bạn chưa có thông báo nào.', textAlign: TextAlign.center),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _items[index];
        final read = _isRead(item);
        final title = _value(item, 'title', 'Title');
        final message = _value(item, 'message', 'Message');
        final createdAt = _value(item, 'createdAt', 'CreatedAt');
        return Card(
          color: read ? Colors.white : const Color(0xFFEFF6FF),
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: read ? const Color(0xFFE2E8F0) : const Color(0xFFBFDBFE),
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            onTap: () => _markRead(item),
            leading: CircleAvatar(
              backgroundColor: read
                  ? const Color(0xFFF1F5F9)
                  : const Color(0xFFDBEAFE),
              child: Icon(
                Icons.notifications_rounded,
                color: read ? Colors.grey : const Color(0xFF2563EB),
              ),
            ),
            title: Text(
              title.isEmpty ? 'Thông báo Hanora' : title,
              style: TextStyle(
                fontWeight: read ? FontWeight.w600 : FontWeight.w800,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(message),
                ],
                if (createdAt.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    createdAt,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

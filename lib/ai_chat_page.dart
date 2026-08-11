import 'package:flutter/material.dart';

import 'services/chat_api.dart';

class AiChatPage extends StatefulWidget {
  const AiChatPage({super.key});

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _messages = [];
  dynamic _sessionId;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sessions = await ChatApi.getSessions();
      if (!mounted) return;
      setState(() => _sessions = sessions);
      if (sessions.isNotEmpty) await _openSession(sessions.first['id']);
    } catch (error) {
      if (mounted) setState(() => _error = _cleanError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSession(dynamic id) async {
    setState(() {
      _sessionId = id;
      _loading = true;
      _error = null;
    });
    try {
      final messages = await ChatApi.getMessages(id);
      if (!mounted) return;
      setState(() => _messages = messages);
      _scrollToBottom();
    } catch (error) {
      if (mounted) setState(() => _error = _cleanError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newSession() async {
    try {
      final session = await ChatApi.createSession();
      if (!mounted) return;
      setState(() {
        _sessions.insert(0, session);
        _sessionId = session['id'];
        _messages = [];
        _error = null;
      });
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _send() async {
    final content = _messageController.text.trim();
    if (content.isEmpty || _sending) return;
    _messageController.clear();
    setState(() {
      _sending = true;
      _messages.add({
        'id': 'local-${DateTime.now().microsecondsSinceEpoch}',
        'role': 'user',
        'content': content,
        'createdAt': DateTime.now().toIso8601String(),
      });
    });
    _scrollToBottom();
    try {
      var id = _sessionId;
      if (id == null) {
        final session = await ChatApi.createSession();
        id = session['id'];
        if (mounted) {
          setState(() {
            _sessionId = id;
            _sessions.insert(0, session);
          });
        }
      }
      final response = await ChatApi.sendMessage(id, content);
      if (!mounted) return;
      setState(() => _messages.add(response));
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _messages.add({
          'role': 'model',
          'content': 'Trợ lý đang gặp lỗi kết nối. ${_cleanError(error)}',
        }),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  void _showError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_cleanError(error))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: Color(0xFF2563EB)),
            SizedBox(width: 8),
            Text('Trợ lý Hanora AI'),
          ],
        ),
        actions: [
          Builder(
            builder: (context) => IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              tooltip: 'Lịch sử hội thoại',
              icon: const Icon(Icons.history_rounded),
            ),
          ),
          IconButton(
            onPressed: _newSession,
            tooltip: 'Hội thoại mới',
            icon: const Icon(Icons.add_comment_rounded),
          ),
        ],
      ),
      drawer: _buildSessionDrawer(),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildSessionDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              title: const Text(
                'Lịch sử hội thoại',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              trailing: IconButton(
                onPressed: _newSession,
                icon: const Icon(Icons.add_rounded),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _sessions.isEmpty
                  ? const Center(child: Text('Chưa có hội thoại'))
                  : ListView.builder(
                      itemCount: _sessions.length,
                      itemBuilder: (context, index) {
                        final session = _sessions[index];
                        final selected = session['id'] == _sessionId;
                        return ListTile(
                          selected: selected,
                          selectedTileColor: const Color(0xFFEFF6FF),
                          leading: Icon(
                            session['isPinned'] == true
                                ? Icons.push_pin_rounded
                                : Icons.chat_bubble_outline_rounded,
                          ),
                          title: Text(
                            (session['title'] ?? 'Hội thoại mới').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            _openSession(session['id']);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadSessions,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Color(0xFFDBEAFE),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 34,
                  color: Color(0xFF2563EB),
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Bạn muốn học gì hôm nay?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 8),
              Text(
                'Hỏi Hanora AI về từ vựng, ngữ pháp hoặc nội dung tiếng Trung.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        final isUser =
            (message['role'] ?? '').toString().toLowerCase() == 'user';
        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 620),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isUser ? const Color(0xFF2563EB) : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isUser ? 18 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 18),
              ),
              border: isUser
                  ? null
                  : Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              (message['content'] ?? '').toString(),
              style: TextStyle(
                color: isUser ? Colors.white : const Color(0xFF1E293B),
                height: 1.45,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildComposer() {
    return SafeArea(
      top: false,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Nhắn tin với Hanora AI…',
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

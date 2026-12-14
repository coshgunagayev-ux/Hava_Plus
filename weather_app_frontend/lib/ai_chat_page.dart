import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiChatPage extends StatefulWidget {
  final String city;
  final String gender;
  const AiChatPage({super.key, required this.city, required this.gender});

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  static const String _host = 'hava-plus.onrender.com';
  final TextEditingController _msgCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  List<dynamic> _chats = [];
  String _activeId = '';
  String _searchQuery = '';
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ai_chats_v2');
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      if (decoded.isNotEmpty && mounted) {
        setState(() {
          _chats = decoded;
          _activeId = (_chats.first['id'] ?? '').toString();
        });
        return;
      }
    }
    _createNewChat(save: false);
  }

  Future<void> _saveChats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ai_chats_v2', jsonEncode(_chats));
  }

  void _createNewChat({bool save = true}) {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    setState(() {
      _chats.insert(0, {'id': id, 'title': 'Yeni çat', 'messages': []});
      _activeId = id;
    });
    if (save) _saveChats();
  }

  Map<String, dynamic> get _activeChat {
    for (final c in _chats) {
      if (c['id'] == _activeId) return c as Map<String, dynamic>;
    }
    if (_chats.isNotEmpty) return _chats.first as Map<String, dynamic>;
    return {'id': '', 'title': 'Yeni çat', 'messages': []};
  }

  void _deleteChat(String id) {
    setState(() {
      _chats.removeWhere((c) => c['id'] == id);
      if (_chats.isEmpty) {
        final nid = DateTime.now().millisecondsSinceEpoch.toString();
        _chats.add({'id': nid, 'title': 'Yeni çat', 'messages': []});
      }
      if (!_chats.any((c) => c['id'] == _activeId)) {
        _activeId = (_chats.first['id'] ?? '').toString();
      }
    });
    _saveChats();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }
  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(uri);
      final resp = await req.close().timeout(const Duration(seconds: 25));
      final body = await resp.transform(utf8.decoder).join();
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  Future<void> _send() async {
    final q = _msgCtrl.text.trim();
    if (q.isEmpty || _sending) return;
    final chat = _activeChat;
    final msgs = chat['messages'] as List<dynamic>;
    final recent = msgs.length > 6 ? msgs.sublist(msgs.length - 6) : msgs;
    final history = recent
        .map((m) => "${m['role'] == 'user' ? 'İstifadəçi' : 'AI'}: ${m['text']}")
        .join('\n');

    _msgCtrl.clear();
    setState(() {
      if (msgs.isEmpty) {
        chat['title'] = q.length > 36 ? '${q.substring(0, 36)}...' : q;
      }
      msgs.add({'role': 'user', 'text': q});
      _sending = true;
    });
    _saveChats();
    _scrollToBottom();

    try {
      final uri = Uri.https(_host, '/api/v1/weather/ai-stylist', {
        'city': widget.city,
        'question': q,
        'gender': widget.gender,
        'history': history,
      });
      final data = await _getJson(uri);
      final ans = (data['answer'] ?? 'Cavab alınmadı.').toString();
      if (!mounted) return;
      setState(() {
        msgs.add({'role': 'ai', 'text': ans});
        _sending = false;
      });
      _saveChats();
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        msgs.add({'role': 'ai', 'text': 'Bağlantı gecikdi, yenidən yoxla.'});
        _sending = false;
      });
      _saveChats();
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = _activeChat;
    final msgs = (chat['messages'] as List<dynamic>?) ?? [];
    final filtered = _chats.where((c) {
      final t = (c['title'] ?? '').toString().toLowerCase();
      return _searchQuery.isEmpty || t.contains(_searchQuery.toLowerCase());
    }).toList();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFF0A192F),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F2342),
          foregroundColor: Colors.white,
          title: Text(
            (chat['title'] ?? 'AI Köməkçi').toString(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: _createNewChat,
            ),
          ],
        ),
        drawer: Drawer(
          backgroundColor: const Color(0xFF0B1528),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: TextField(
                    controller: _searchCtrl,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, color: Colors.white54),
                      hintText: 'Çatları axtarın',
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.add_circle_outline, color: Color(0xFF38BDF8)),
                  title: const Text('Yeni çat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    _createNewChat();
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text('Sonuncular', style: TextStyle(color: Colors.white54, fontSize: 12)),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i] as Map<String, dynamic>;
                      final sel = c['id'] == _activeId;
                      return ListTile(
                        selected: sel,
                        selectedTileColor: Colors.white.withValues(alpha: 0.1),
                        leading: const Icon(Icons.chat_bubble_outline, color: Colors.white70, size: 18),
                        title: Text(
                          (c['title'] ?? 'Yeni çat').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.white38, size: 18),
                          onPressed: () => _deleteChat((c['id'] ?? '').toString()),
                        ),
                        onTap: () {
                          setState(() => _activeId = (c['id'] ?? '').toString());
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: msgs.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            '✨ Salam! İstənilən sualı yaz — hər söhbət avtomatik başlıqla yadda saxlanacaq.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white60, fontSize: 15),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.all(14),
                        itemCount: msgs.length,
                        itemBuilder: (_, i) {
                          final m = msgs[i] as Map<String, dynamic>;
                          final isUser = m['role'] == 'user';
                          return Align(
                            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              constraints: const BoxConstraints(maxWidth: 300),
                              decoration: BoxDecoration(
                                color: isUser ? const Color(0xFF0284C7) : Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                (m['text'] ?? '').toString(),
                                style: const TextStyle(color: Colors.white, fontSize: 14.5, height: 1.4),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_sending)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text('AI yazır...', style: TextStyle(color: Colors.white60, fontSize: 12)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        autocorrect: false,
                        enableSuggestions: false,
                        smartDashesType: SmartDashesType.disabled,
                        smartQuotesType: SmartQuotesType.disabled,
                        spellCheckConfiguration: const SpellCheckConfiguration.disabled(),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Sualını yaz...',
                          hintStyle: const TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.1),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      style: IconButton.styleFrom(backgroundColor: const Color(0xFF38BDF8)),
                      icon: const Icon(Icons.send, color: Colors.black),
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
}

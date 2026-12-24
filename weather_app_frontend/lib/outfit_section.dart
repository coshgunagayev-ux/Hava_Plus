import 'ai_chat_page.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OutfitSection extends StatefulWidget {
  final String city;
  const OutfitSection({super.key, required this.city});

  @override
  State<OutfitSection> createState() => _OutfitSectionState();
}

class _OutfitSectionState extends State<OutfitSection> {
  static const String _host = 'hava-plus.onrender.com';

  final Map<String, String> _occasions = const {
    'casual': 'Gəzinti',
    'office': 'İş / Ofis',
    'sport': 'İdman',
    'evening': 'Axşam',
  };

  String _occasion = 'casual';
  String _gender = 'men';
  bool _loading = true;
  List<dynamic> _items = [];
  List<dynamic> _indexes = [];

  final TextEditingController _questionController = TextEditingController();
  final List<dynamic> _messages = [];
  bool _aiLoading = false;

  @override
  void initState() {
    super.initState();
    _loadOutfit();
    _loadChatHistory();
  }

  @override
  void didUpdateWidget(covariant OutfitSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.city != widget.city) {
      _loadOutfit();
    }
  }

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ai_chat_history');
    if (raw != null && raw.isNotEmpty) {
      final list = jsonDecode(raw) as List<dynamic>;
      if (mounted) setState(() => _messages.addAll(list));
    }
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ai_chat_history', jsonEncode(_messages));
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(uri);
      final resp = await req.close().timeout(const Duration(seconds: 20));
      final body = await resp.transform(utf8.decoder).join();
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  Future<void> _loadOutfit() async {
    setState(() => _loading = true);
    try {
      final uri = Uri.https(_host, '/api/v1/weather/outfit', {
        'city': widget.city,
        'occasion': _occasion,
        'gender': _gender,
      });
      final data = await _getJson(uri);
      if (!mounted) return;
      setState(() {
        _items = (data['items'] as List<dynamic>?) ?? [];
        _indexes = _parseIndexes(data['indexes']);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<dynamic> _parseIndexes(dynamic raw) {
    if (raw is! Map) return [];
    const labels = {
      'car_wash': 'Avtoyuma',
      'umbrella': 'Çətir',
      'comfort': 'Rahatlıq',
    };
    return [
      for (final e in labels.entries)
        if (raw[e.key] != null) {'label': e.value, 'status': raw[e.key]},
    ];
  }

  Future<void> _askAi() async {
    final q = _questionController.text.trim();
    if (q.isEmpty || _aiLoading) return;

    final recent = _messages.length > 6
        ? _messages.sublist(_messages.length - 6)
        : _messages;
    final historyText = recent
        .map((m) => "${m['role'] == 'user' ? 'İstifadəçi' : 'AI'}: ${m['text']}")
        .join('\n');

    _questionController.clear();
    setState(() {
      _messages.add({'role': 'user', 'text': q});
      _aiLoading = true;
    });

    try {
      final uri = Uri.https(_host, '/api/v1/weather/ai-stylist', {
        'city': widget.city,
        'question': q,
        'gender': _gender,
        'history': historyText,
      });
      final data = await _getJson(uri);
      final ans = (data['answer'] ?? 'Cavab alınmadı.').toString();
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'ai', 'text': ans});
      _saveChatHistory();
        _aiLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'ai',
          'text': 'Bağlantı gecikdi, zəhmət olmasa bir də yoxla.',
        });
        _aiLoading = false;
      });
    }
  }

  IconData _slotIcon(String? name) {
    switch (name) {
      case 'coat':
        return Icons.checkroom;
      case 'sweater':
        return Icons.dry_cleaning;
      case 'pants':
        return Icons.accessibility_new;
      default:
        return Icons.directions_walk;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '✨ Haraya gedirsən?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _genderChip('men', 'Kişi'),
                  const SizedBox(width: 6),
                  _genderChip('women', 'Qadın'),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _occasions.entries.map((e) {
                    final selected = _occasion == e.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _occasion = e.key);
                          _loadOutfit();
                        },
                        selectedColor: const Color(0xFF38BDF8),
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Text(
                  'Kombin yüklənir...',
                  style: TextStyle(color: Colors.white70),
                )
              else if (_items.isEmpty)
                const Text(
                  'Kombin məlumatı tapılmadı.',
                  style: TextStyle(color: Colors.white70),
                )
              else
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final item = _items[i] as Map<String, dynamic>;
                      return Container(
                        width: 145,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _slotIcon(item['icon']?.toString()),
                                  color: const Color(0xFF38BDF8),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    (item['slot'] ?? '').toString(),
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              (item['name'] ?? '').toString(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              (item['color'] ?? '').toString(),
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              if (_indexes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _indexes.map((idx) {
                    final m = idx as Map<String, dynamic>;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "${m['label']}: ${m['status']}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '✨ AI Köməkçi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AiChatPage(city: widget.city, gender: _gender)),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16, color: Color(0xFF38BDF8)),
                    label: const Text('Tam pəncərə', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12)),
                  ),
                  if (_messages.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(() => _messages.clear());
                        SharedPreferences.getInstance().then((p) => p.remove('ai_chat_history'));
                      },
                      child: const Text(
                        'Təmizlə',
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ),
                ],
              ),
              if (_messages.isNotEmpty) ...[
                const SizedBox(height: 8),
                ..._messages.map((msg) {
                  final isUser = msg['role'] == 'user';
                  return Align(
                    alignment:
                        isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      constraints: const BoxConstraints(maxWidth: 280),
                      decoration: BoxDecoration(
                        color: isUser
                            ? const Color(0xFF0284C7)
                            : Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        (msg['text'] ?? '').toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  );
                }),
              ],
              if (_aiLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'AI yazır...',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      autocorrect: false,
                      enableSuggestions: false,
                      smartDashesType: SmartDashesType.disabled,
                      smartQuotesType: SmartQuotesType.disabled,
                      spellCheckConfiguration: const SpellCheckConfiguration.disabled(),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _askAi(),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Mesaj yaz...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.1),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _aiLoading ? null : _askAi,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF38BDF8),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Soruş',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _genderChip(String key, String label) {
    final selected = _gender == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _gender = key);
        _loadOutfit();
      },
      selectedColor: const Color(0xFF38BDF8),
      backgroundColor: Colors.white.withValues(alpha: 0.1),
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
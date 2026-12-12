import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class OutfitSection extends StatefulWidget {
  final String city;
  const OutfitSection({super.key, required this.city});

  @override
  State<OutfitSection> createState() => _OutfitSectionState();
}

class _OutfitSectionState extends State<OutfitSection> {
  static const String _baseUrl = 'https://hava-plus.onrender.com';

  final Map<String, String> _occasions = const {
    'casual': 'Gəzinti',
    'office': 'İş / Ofis',
    'sport': 'İdman',
    'evening': 'Axşam',
  };

  final TextEditingController _aiController = TextEditingController();

  String _selectedGender = 'men';
  String _selectedOccasion = 'casual';
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _aiLoading = false;
  String? _aiAnswer;
  bool _imageLoading = false;
  Uint8List? _outfitImageBytes;
  String? _imageError;

  @override
  void initState() {
    super.initState();
    _fetchOutfit();
  }

  @override
  void didUpdateWidget(covariant OutfitSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.city != widget.city) {
      _aiAnswer = null;
      _outfitImageBytes = null;
      _imageError = null;
      _fetchOutfit();
    }
  }

  Future<void> _fetchOutfit() async {
    setState(() => _loading = true);
    final client = HttpClient();
    try {
      final city = Uri.encodeComponent(widget.city);
      final req = await client.getUrl(
        Uri.parse(
          '$_baseUrl/api/v1/weather/outfit?city=$city&occasion=$_selectedOccasion&gender=$_selectedGender',
        ),
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _data = decoded;
            _loading = false;
          });
        }
        return;
      }
    } catch (_) {} finally {
      client.close();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _askAiStylist() async {
    final q = _aiController.text.trim().isEmpty
        ? 'Bu gün nə geyinim?'
        : _aiController.text.trim();
    setState(() => _aiLoading = true);

    final client = HttpClient();
    try {
      final city = Uri.encodeComponent(widget.city);
      final question = Uri.encodeComponent(q);
      final req = await client.getUrl(
        Uri.parse(
          '$_baseUrl/api/v1/weather/ai-stylist?city=$city&question=$question&gender=$_selectedGender',
        ),
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _aiAnswer = '${decoded['answer']}';
            _aiLoading = false;
          });
        }
        return;
      }
    } catch (_) {} finally {
      client.close();
    }
    if (mounted) {
      setState(() {
        _aiAnswer = 'AI cavab verə bilmədi. Bir az sonra yenə yoxla.';
        _aiLoading = false;
      });
    }
  }

  Future<void> _generateOutfitImage() async {
    setState(() {
      _imageLoading = true;
      _imageError = null;
    });

    final client = HttpClient();
    try {
      final city = Uri.encodeComponent(widget.city);
      final req = await client.getUrl(
        Uri.parse(
          '$_baseUrl/api/v1/weather/ai-outfit-image?city=$city&occasion=$_selectedOccasion&gender=$_selectedGender',
        ),
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      if (decoded['image_base64'] is String) {
        final bytes = base64Decode(decoded['image_base64'] as String);
        if (mounted) {
          setState(() {
            _outfitImageBytes = bytes;
            _imageLoading = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _imageError = '${decoded['error'] ?? 'Şəkil yaradıla bilmədi.'}';
          _imageLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _imageError = 'Serverlə əlaqə xətası.';
          _imageLoading = false;
        });
      }
    } finally {
      client.close();
    }
  }

  IconData _slotIcon(String iconName) {
    switch (iconName) {
      case 'coat':
        return Icons.checkroom_rounded;
      case 'shirt':
      case 'sweater':
        return Icons.dry_cleaning_rounded;
      case 'pants':
        return Icons.accessibility_new_rounded;
      case 'shoes':
        return Icons.ice_skating_rounded;
      case 'umbrella':
        return Icons.umbrella_rounded;
      case 'scarf':
        return Icons.ac_unit_rounded;
      default:
        return Icons.style_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = (_data?['items'] as List<dynamic>?) ?? [];
    final indexes = (_data?['indexes'] as Map<String, dynamic>?) ?? {};

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFF38BDF8), size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Haraya gedirsən?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ChoiceChip(
                label: const Text('Kişi', style: TextStyle(fontSize: 12)),
                selected: _selectedGender == 'men',
                selectedColor: const Color(0xFF38BDF8),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                labelStyle: TextStyle(
                  color: _selectedGender == 'men'
                      ? const Color(0xFF0B132B)
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (_) {
                  setState(() => _selectedGender = 'men');
                  _fetchOutfit();
                },
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('Qadın', style: TextStyle(fontSize: 12)),
                selected: _selectedGender == 'women',
                selectedColor: const Color(0xFF38BDF8),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                labelStyle: TextStyle(
                  color: _selectedGender == 'women'
                      ? const Color(0xFF0B132B)
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (_) {
                  setState(() => _selectedGender = 'women');
                  _fetchOutfit();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _occasions.entries.map((entry) {
                final active = entry.key == _selectedOccasion;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: active,
                    selectedColor: const Color(0xFF38BDF8),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    labelStyle: TextStyle(
                      color: active ? const Color(0xFF0B132B) : Colors.white,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedOccasion = entry.key);
                      _fetchOutfit();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
              ),
            )
          else if (_data == null)
            const Text(
              'Kombin yüklənir...',
              style: TextStyle(color: Colors.white60),
            )
          else ...[
            SizedBox(
              height: 142,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final item = items[i] as Map<String, dynamic>;
                  return Container(
                    width: 148,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _slotIcon('${item['icon']}'),
                              color: const Color(0xFF38BDF8),
                              size: 22,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${item['slot']}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white60,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${item['name']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Rəng: ${item['color']}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF38BDF8),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '🚗 Maşın yuma: ${indexes['car_wash'] ?? '-'}',
              style: const TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 4),
            Text(
              '☂️ Çətir: ${indexes['umbrella'] ?? '-'}  •  🌡️ ${indexes['comfort'] ?? ''}',
              style: const TextStyle(fontSize: 13, color: Colors.white70),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _imageLoading ? null : _generateOutfitImage,
              icon: const Icon(Icons.palette_outlined, color: Color(0xFF38BDF8)),
              label: Text(
                _imageLoading ? 'Şəkil yaradılır...' : '🎨 AI ilə Kombin Şəkli Yarat',
                style: const TextStyle(color: Colors.white),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: const Color(0xFF38BDF8).withValues(alpha: 0.6)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (_imageLoading) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(color: Color(0xFF38BDF8)),
          ] else if (_outfitImageBytes != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _outfitImageBytes!,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ] else if (_imageError != null) ...[
            const SizedBox(height: 8),
            Text(
              _imageError!,
              style: const TextStyle(fontSize: 12, color: Colors.amberAccent),
            ),
          ],
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.14)),
          const SizedBox(height: 10),
          const Text(
            '✨ AI Stilistdən soruş',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aiController,
                  decoration: InputDecoration(
                    hintText: 'Məs: Axşam bulvara gedirəm...',
                    hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.08),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _aiLoading ? null : _askAiStylist,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF38BDF8),
                  foregroundColor: const Color(0xFF0B132B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Soruş',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          if (_aiLoading) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(color: Color(0xFF38BDF8)),
          ] else if (_aiAnswer != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                _aiAnswer!,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
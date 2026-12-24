import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'notification_service.dart';
import 'outfit_section.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.init();
  } catch (e) {
    // Bildiriş xətası tətbiqin açılmasına mane olmamalıdır.
    debugPrint('Bildiriş servisi işə düşmədi: $e');
  }
  runApp(const HavaPlusApp());
}

class HavaPlusApp extends StatelessWidget {
  const HavaPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HavaPlus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B132B),
      ),
      home: const WeatherScreen(),
    );
  }
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  static const String _baseUrl = 'https://hava-plus.onrender.com';
  static const String _azAlphabet = 'abcçdeəfgğhxıijkqlmnoöprsştuüvyz';

  final TextEditingController _searchController = TextEditingController();

  String _selectedCity = 'Bakı';
  Map<String, dynamic>? _weather;
  List<dynamic> _forecast = [];
  List<String> _regions = [];
  List<String> _favorites = ['Bakı'];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _fetchRegions(),
      _fetchFavorites(),
      _fetchWeatherAndForecast(_selectedCity),
    ]);
  }

  int _azCompare(String a, String b) {
    final s1 = a.toLowerCase();
    final s2 = b.toLowerCase();
    final minLen = s1.length < s2.length ? s1.length : s2.length;
    for (int i = 0; i < minLen; i++) {
      final i1 = _azAlphabet.indexOf(s1[i]);
      final i2 = _azAlphabet.indexOf(s2[i]);
      if (i1 != i2) {
        if (i1 == -1) return 1;
        if (i2 == -1) return -1;
        return i1.compareTo(i2);
      }
    }
    return s1.length.compareTo(s2.length);
  }

  Future<dynamic> _getJson(String path) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse('$_baseUrl$path'));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(body);
      }
      throw Exception('Xəta: ${res.statusCode}');
    } finally {
      client.close();
    }
  }

  Future<void> _fetchRegions() async {
    try {
      final data = await _getJson('/api/v1/weather/regions');
      if (data is List) {
        final list = data.map((e) => e.toString()).toList()..sort(_azCompare);
        if (mounted) setState(() => _regions = list);
      }
    } catch (_) {}
  }

  Future<void> _fetchFavorites() async {
    try {
      final data = await _getJson('/api/v1/favorites');
      if (data is List) {
        final list = data
            .map((e) => e is String ? e : (e['city'] ?? '').toString())
            .where((e) => e.isNotEmpty)
            .toList()
          ..sort(_azCompare);
        if (mounted && list.isNotEmpty) {
          setState(() => _favorites = list);
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchWeatherAndForecast(String city) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final encoded = Uri.encodeComponent(city);
      final weatherData = await _getJson('/api/v1/weather?city=$encoded');

      List<dynamic> forecastList = [];
      try {
        final forecastData =
            await _getJson('/api/v1/weather/forecast?city=$encoded');
        if (forecastData is Map && forecastData['forecast'] is List) {
          forecastList = List<dynamic>.from(forecastData['forecast'] as List);
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _weather = Map<String, dynamic>.from(weatherData as Map);
          _selectedCity = (_weather?['city'] ?? city).toString();
          _forecast = forecastList;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Məlumat alınmadı. Bölgə adını yoxlayın.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite() async {
    final city = _selectedCity;
    final isFav = _favorites.contains(city);
    final uri = Uri.parse('$_baseUrl/api/v1/favorites')
        .replace(queryParameters: {'city': city});
    final client = HttpClient();
    try {
      final req =
          isFav ? await client.deleteUrl(uri) : await client.postUrl(uri);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('Xəta: ${res.statusCode}');
      }
      // Server yenilənmiş siyahını qaytarır (boş siyahı da ola bilər).
      final list = (jsonDecode(body) as List).map((e) => e.toString()).toList()
        ..sort(_azCompare);
      if (mounted) setState(() => _favorites = list);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sevimlilər yenilənmədi.')),
        );
      }
    } finally {
      client.close();
    }
  }

  Future<void> _triggerMorningBrief() async {
    final client = HttpClient();
    try {
      final encoded = Uri.encodeComponent(_selectedCity);
      final req = await client.getUrl(
        Uri.parse('$_baseUrl/api/v1/weather/morning-brief?city=$encoded'),
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final data = jsonDecode(body) as Map<String, dynamic>;

      final title = '${data['title']}';
      final msgBody = '${data['body']}';

      await NotificationService.requestPermission();
      await NotificationService.scheduleDailyMorning(
        title: title,
        body: msgBody,
      );
      await NotificationService.showWeatherAlert(title, msgBody);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('07:30 gündəlik bildiriş aktiv edildi!'),
            backgroundColor: Color(0xFF1E88E5),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bildiriş göndərilə bilmədi.')),
        );
      }
    } finally {
      client.close();
    }
  }

  IconData _conditionIcon(String condition, [int? code]) {
    if (code != null) {
      if (code == 0) return Icons.wb_sunny_rounded;
      if (code == 1 || code == 2 || code == 3) return Icons.cloud_rounded;
      if (code == 45 || code == 48) return Icons.foggy;
      if (code >= 71 && code <= 86) return Icons.ac_unit_rounded;
      if (code >= 95) return Icons.flash_on_rounded;
      if (code >= 51) return Icons.grain_rounded;
    }
    final c = condition.toLowerCase();
    if (c.contains('açıq') || c.contains('günəş')) return Icons.wb_sunny_rounded;
    if (c.contains('yağış')) return Icons.grain_rounded;
    if (c.contains('qar')) return Icons.ac_unit_rounded;
    if (c.contains('şimşək')) return Icons.flash_on_rounded;
    return Icons.cloud_rounded;
  }

  String _formatDate(String isoDate) {
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return isoDate;
    const months = [
      '', 'Yan', 'Fev', 'Mar', 'Apr', 'May', 'İyn',
      'İyl', 'Avq', 'Sen', 'Okt', 'Noy', 'Dek'
    ];
    const weekdays = ['', 'B.e', 'Ç.a', 'Ç.', 'C.a', 'C.', 'Ş.', 'B.'];
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'Bu gün';
    }
    return '${dt.day} ${months[dt.month]} • ${weekdays[dt.weekday]}';
  }

  void _openRegionsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111C3A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String filter = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = _regions
                .where((r) => r.toLowerCase().contains(filter.toLowerCase()))
                .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.75,
              maxChildSize: 0.92,
              builder: (_, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white30,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const Text(
                        'Bölgələr (A–Z)',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
          autocorrect: false,
          enableSuggestions: false,
                        onChanged: (v) => setModalState(() => filter = v),
                        decoration: InputDecoration(
                          hintText: 'Bölgə axtar (məs: Şəki, Quba)...',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(child: Text('Bölgə tapılmadı'))
                            : ListView.separated(
                                controller: scrollController,
                                itemCount: filtered.length,
                                separatorBuilder: (context, index) => Divider(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  height: 1,
                                ),
                                itemBuilder: (context, i) {
                                  final city = filtered[i];
                                  final selected = city == _selectedCity;
                                  return ListTile(
                                    title: Text(
                                      city,
                                      style: TextStyle(
                                        fontWeight: selected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: selected
                                            ? const Color(0xFF38BDF8)
                                            : Colors.white,
                                      ),
                                    ),
                                    trailing: selected
                                        ? const Icon(
                                            Icons.check_circle,
                                            color: Color(0xFF38BDF8),
                                          )
                                        : const Icon(
                                            Icons.chevron_right,
                                            color: Colors.white38,
                                          ),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _fetchWeatherAndForecast(city);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _glassCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFav = _favorites.contains(_selectedCity);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0B132B),
              Color(0xFF1C2541),
              Color(0xFF1D4E89),
            ],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => _fetchWeatherAndForecast(_selectedCity),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.wb_cloudy_rounded,
                      color: Color(0xFF38BDF8),
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'HavaPlus',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _openRegionsSheet,
                      tooltip: 'Bölgələr (A–Z)',
                      icon: const Icon(Icons.list_alt_rounded),
                    ),
                    IconButton(
                      onPressed: _triggerMorningBrief,
                      tooltip: '07:30 Bildiriş',
                      icon: const Icon(Icons.notifications_active_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
          autocorrect: false,
          enableSuggestions: false,
                        controller: _searchController,
                        onSubmitted: (v) {
                          if (v.trim().isNotEmpty) {
                            _fetchWeatherAndForecast(v.trim());
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'Şəhər və ya rayon yaz...',
                          hintStyle: const TextStyle(color: Colors.white54),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.white70,
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.10),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                            horizontal: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final txt = _searchController.text.trim();
                        if (txt.isNotEmpty) _fetchWeatherAndForecast(txt);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF38BDF8),
                        foregroundColor: const Color(0xFF0B132B),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Axtar',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ActionChip(
                        avatar: const Icon(
                          Icons.sort_by_alpha,
                          size: 16,
                          color: Color(0xFF38BDF8),
                        ),
                        label: const Text('Bölgələr (A–Z)'),
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        onPressed: _openRegionsSheet,
                      ),
                      const SizedBox(width: 8),
                      ..._favorites.map((city) {
                        final active = city == _selectedCity;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(city),
                            selected: active,
                            selectedColor: const Color(0xFF38BDF8),
                            backgroundColor: Colors.white.withValues(alpha: 0.10),
                            labelStyle: TextStyle(
                              color: active
                                  ? const Color(0xFF0B132B)
                                  : Colors.white,
                              fontWeight:
                                  active ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (_) => _fetchWeatherAndForecast(city),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
                    ),
                  )
                else if (_error != null)
                  _glassCard(
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.amberAccent),
                    ),
                  )
                else if (_weather != null) ...[
                  _glassCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${_weather!['city']}, ${_weather!['country'] ?? 'Azərbaycan'}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            IconButton(
                              onPressed: _toggleFavorite,
                              icon: Icon(
                                isFav ? Icons.star_rounded : Icons.star_border_rounded,
                                color: isFav ? Colors.amber : Colors.white60,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _conditionIcon('${_weather!['condition']}'),
                              size: 56,
                              color: const Color(0xFF38BDF8),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              '${_weather!['temperature_c']}°',
                              style: const TextStyle(
                                fontSize: 60,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_weather!['condition']}  •  Hiss olunan: ${_weather!['feels_like_c']}°C',
                          style: const TextStyle(
                            fontSize: 15,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Külək: ${_weather!['wind_speed_kmh']} km/s  •  Yağış: ${_weather!['rain_probability']}%',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _glassCard(
                          child: Column(
                            children: [
                              const Text(
                                'Günorta (14:00)',
                                style: TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${_weather!['noon_temp_c']} °C',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _glassCard(
                          child: Column(
                            children: [
                              const Text(
                                'Axşam (20:00)',
                                style: TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${_weather!['evening_temp_c']} °C',
                                style: const TextStyle(
                                  fontSize: 22,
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
                  if (_weather!['advice'] is List &&
                      (_weather!['advice'] as List).isNotEmpty)
                    _glassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.checkroom_rounded,
                                color: Color(0xFF38BDF8),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Bugün nə geyinməli?',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...(_weather!['advice'] as List).map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                '• $item',
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  OutfitSection(city: _selectedCity),
                  const SizedBox(height: 12),
                  _glassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: Color(0xFF38BDF8),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${_forecast.length} Günlük Proqnoz',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_forecast.isEmpty)
                          const Text(
                            'Çoxgünlük proqnoz yüklənir...',
                            style: TextStyle(color: Colors.white60),
                          )
                        else
                          ..._forecast.map((day) {
                            final code = day['weather_code'] as int?;
                            final rain = day['rain_probability'] ?? 0;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 112,
                                    child: Text(
                                      _formatDate('${day['date']}'),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    _conditionIcon(
                                      '${day['condition']}',
                                      code,
                                    ),
                                    size: 20,
                                    color: const Color(0xFF38BDF8),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 46,
                                    child: Text(
                                      '$rain%',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.lightBlueAccent,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${day['temp_min']}°',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white60,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${day['temp_max']}°',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
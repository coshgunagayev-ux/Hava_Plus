import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const HavaPlusApp());
}

class HavaPlusApp extends StatelessWidget {
  const HavaPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HavaPlus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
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
  final TextEditingController _cityController = TextEditingController(text: 'Bakı');
  List<String> _favorites = ['Bakı', 'Gəncə', 'Şəki', 'Qəbələ'];
  Map<String, dynamic>? _weather;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _fetchWeather('Bakı');
  }

  Future<void> _loadFavorites() async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse('https://hava-plus.onrender.com/api/v1/favorites'));
      final res = await req.close();
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final list = (jsonDecode(body) as List<dynamic>).cast<String>();
        if (list.isNotEmpty) {
          setState(() => _favorites = list);
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
  }

  Future<void> _saveFavorite(String city) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse(
        'https://hava-plus.onrender.com/api/v1/favorites?city=${Uri.encodeComponent(city.trim())}',
      );
      final req = await client.postUrl(uri);
      final res = await req.close();
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final list = (jsonDecode(body) as List<dynamic>).cast<String>();
        setState(() => _favorites = list);
      }
    } finally {
      client.close();
    }
  }

  Future<void> _showMorningNotification(String city) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse(
        'https://hava-plus.onrender.com/api/v1/weather/morning-brief?city=${Uri.encodeComponent(city.trim())}',
      );
      final req = await client.getUrl(uri);
      final res = await req.close();
      if (res.statusCode == 200 && mounted) {
        final body = await res.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        showDialog(
          context: 'BuildContext' as BuildContext,
          builder: (_) => AlertDialog(
            title: Text('🔔 ${data['title']}'),
            content: Text('${data['body']}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Bağla')),
            ],
          ),
        );
      }
    } finally {
      client.close();
    }
  }

  Future<void> _fetchWeather(String city) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final client = HttpClient();
    try {
      final uri = Uri.parse(
        'https://hava-plus.onrender.com/api/v1/weather?city=${Uri.encodeComponent(city.trim())}',
      );
      final request = await client.getUrl(uri);
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        setState(() {
          _weather = jsonDecode(body) as Map<String, dynamic>;
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Xəta (${response.statusCode}): Bölgə tapılmadı';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Back-End qoşulmadı (uvicorn 8000 portunda işləyirmi?)';
        _loading = false;
      });
    } finally {
      client.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final adviceList = (_weather?['advice'] as List<dynamic>?) ?? [];
    final currentCity = (_weather?['city'] as String?) ?? 'Bakı';

    return Scaffold(
      appBar: AppBar(
        title: const Text('HavaPlus — Azərbaycan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: '07:30 Səhər Bildirişini Sına',
            onPressed: () => _showMorningNotification(currentCity),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'Şəhər və ya rayon (məs: Şahbuz, Qax)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _fetchWeather(_cityController.text),
                  child: const Text('Axtar'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _favorites.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final region = _favorites[index];
                  return ActionChip(
                    label: Text(region),
                    onPressed: () {
                      _cityController.text = region;
                      _fetchWeather(region);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 16)),
            if (!_loading && _error == null && _weather != null) ...[
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${_weather!['city']}, ${_weather!['country']}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.star_border, color: Colors.amber),
                            onPressed: () => _saveFavorite(currentCity),
                          ),
                        ],
                      ),
                      Text(
                        '${_weather!['temperature_c']} °C',
                        style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Hiss olunan: ${_weather!['feels_like_c']} °C • ${_weather!['condition']}',
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Külək: ${_weather!['wind_speed_kmh']} km/s  |  Yağış: ${_weather!['rain_probability']}%',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            const Text('Günorta (14:00)', style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text(
                              '${_weather!['noon_temp_c'] ?? '-'} °C',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            const Text('Axşam (20:00)', style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text(
                              '${_weather!['evening_temp_c'] ?? '-'} °C',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bugün nə geyinməli?',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      for (final item in adviceList)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('• $item', style: const TextStyle(fontSize: 15)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

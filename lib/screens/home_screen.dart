import 'package:flutter/material.dart';

import '../models/air_quality.dart';
import '../services/air_quality_service.dart';
import '../services/storage_service.dart';
import '../widgets/aqi_scale_bar.dart';
import '../widgets/pollutant_tile.dart';
import '../widgets/wind_background.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _neutralBg = Color(0xFFF4F5F7);
  static const Color _neutralWind = Color(0xFF78909C); // abu kebiruan

  static const List<String> _popularCities = [
    'Makassar',
    'Jakarta',
    'Denpasar',
    'Surabaya',
    'Bandung',
  ];

  // Frasa singkat per kategori, urutan sama dengan AirQuality.levels
  static const List<String> _levelMeanings = [
    'Udara segar, aman buat semua',
    'Aman, kecuali yang sangat sensitif',
    'Yang sensitif perlu hati-hati',
    'Semua orang mulai terdampak',
    'Hindari aktivitas di luar',
    'Kondisi darurat kesehatan',
  ];

  final _controller = TextEditingController();
  final _airQualityService = AirQualityService();
  final _storageService = StorageService();

  // Future disimpan di state, bukan dibuat di build()
  Future<AirQuality>? _futureAirQuality;
  String _lastSearchedCity = '';
  List<String> _recentCities = [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Muat riwayat + kota terakhir dari penyimpanan, lalu langsung cari
  Future<void> _loadInitial() async {
    final recents = await _storageService.getRecentCities();
    final city = await _storageService.getLastCity();
    if (!mounted) return;
    setState(() => _recentCities = recents);
    if (city == null || city.isEmpty) return;
    _controller.text = city;
    _search(city);
  }

  void _search(String input) {
    final city = input.trim();
    if (city.isEmpty) return;
    setState(() {
      _lastSearchedCity = city;
      _futureAirQuality = _fetchAndSave(city);
    });
  }

  // Simpan kota & riwayat hanya kalau fetch berhasil
  Future<AirQuality> _fetchAndSave(String city) async {
    final result = await _airQualityService.fetchByCity(city);
    // Pakai nama hasil (sudah bersih/terkoreksi), bukan teks input
    await _storageService.saveLastCity(result.cityName);
    await _storageService.addRecentCity(result.cityName);
    final recents = await _storageService.getRecentCities();
    if (mounted) {
      _controller.text = result.cityName;
      setState(() => _recentCities = recents);
    }
    return result;
  }

  void _searchFromChip(String city) {
    _controller.text = city;
    _search(city);
  }

  Future<void> _refresh() async {
    if (_lastSearchedCity.isEmpty) return;
    _search(_lastSearchedCity);
    try {
      await _futureAirQuality;
    } catch (_) {
      // Error sudah ditampilkan oleh FutureBuilder
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AirQuality>(
      future: _futureAirQuality,
      builder: (context, snapshot) {
        final isEmpty = _futureAirQuality == null;
        final isLoading =
            !isEmpty && snapshot.connectionState == ConnectionState.waiting;
        final hasError = !isEmpty && !isLoading && snapshot.hasError;
        final data = (!isEmpty && !isLoading && snapshot.hasData)
            ? snapshot.data
            : null;

        // Latar = warna AQI yang sangat dipudarkan; netral kalau belum ada data
        final bg = data == null
            ? _neutralBg
            : Color.lerp(Colors.white, Color(data.colorValue), 0.18)!;
        final windColor = data == null ? _neutralWind : Color(data.colorValue);

        final String stateKey;
        final Widget content;
        if (isLoading) {
          stateKey = 'loading';
          content = _buildLoading(context);
        } else if (hasError) {
          stateKey = 'error';
          content = _buildError(context, snapshot.error);
        } else if (data != null) {
          stateKey = 'success';
          content = _buildResult(context, data);
        } else {
          stateKey = 'empty';
          content = _buildEmpty(context);
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          color: bg,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(child: WindBackground(color: windColor)),
              Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  centerTitle: false,
                  title: Text(
                    'Air Quality',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                body: SafeArea(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSearch(),
                                if (_recentCities.isNotEmpty) _buildRecent(),
                                const SizedBox(height: 28),
                                SizedBox(
                                  width: double.infinity,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 350),
                                    transitionBuilder: _fadeSlide,
                                    layoutBuilder: (current, previous) => Stack(
                                      alignment: Alignment.topLeft,
                                      children: [...previous, ?current],
                                    ),
                                    child: KeyedSubtree(
                                      key: ValueKey(stateKey),
                                      child: content,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Fade + geser sedikit dari bawah
  Widget _fadeSlide(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onSubmitted: _search,
      decoration: InputDecoration(
        hintText: 'Cari kota',
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.75),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Cari',
          onPressed: () => _search(_controller.text),
        ),
      ),
    );
  }

  Widget _cityChips(List<String> cities) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final city in cities)
          ActionChip(
            label: Text(city),
            backgroundColor: Colors.white.withValues(alpha: 0.6),
            side: BorderSide.none,
            onPressed: () => _searchFromChip(city),
          ),
      ],
    );
  }

  Widget _buildRecent() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _cityChips(_recentCities),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cek udara\ndi kotamu.',
          style: textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Ketik nama kota di atas, lalu lihat seberapa bersih udaranya sekarang.',
          style: textTheme.bodyMedium?.copyWith(color: scheme.outline),
        ),
        // Kota populer hanya kalau belum ada riwayat
        if (_recentCities.isEmpty) ...[
          const SizedBox(height: 20),
          _cityChips(_popularCities),
        ],
        const SizedBox(height: 36),
        Text(
          'SKALA KUALITAS UDARA',
          style: textTheme.labelSmall?.copyWith(
            color: scheme.outline,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < AirQuality.levels.length; i++)
          _buildLegendRow(context, i),
      ],
    );
  }

  Widget _buildLegendRow(BuildContext context, int i) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final level = AirQuality.levels[i];
    final min = i == 0 ? 0 : AirQuality.levels[i - 1].max + 1;
    final range = i == AirQuality.levels.length - 1 ? '$min+' : '$min–${level.max}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Color(level.color),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 60,
            child: Text(
              range,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level.name,
                  style: textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  _levelMeanings[i],
                  style: textTheme.bodySmall?.copyWith(color: scheme.outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            'Mengambil data kualitas udara...',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, Object? error) {
    final scheme = Theme.of(context).colorScheme;
    final message = error.toString().replaceFirst('Exception: ', '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.cloud_off, size: 40, color: scheme.outline),
        const SizedBox(height: 12),
        Text(message, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => _search(_lastSearchedCity),
          child: const Text('Coba Lagi'),
        ),
      ],
    );
  }

  String _fmt(double? v) {
    if (v == null) return '-';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  }

  Widget _buildResult(BuildContext context, AirQuality data) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final aqiColor = Color(data.colorValue);
    // Teks pill: gelap di warna terang, putih di warna gelap
    final pillText =
        aqiColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
    final aqi = data.aqi;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.cityName,
          style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (data.locationDetail != null || data.updatedAt != null) ...[
          const SizedBox(height: 4),
          Text(
            [
              if (data.locationDetail != null) data.locationDetail!,
              if (data.updatedAt != null) 'Diperbarui ${data.updatedAt}',
            ].join(' · '),
            style: textTheme.bodySmall?.copyWith(color: scheme.outline),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // FittedBox: angka mengecil otomatis kalau layar sempit
            Flexible(
              flex: 3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: aqi == null
                    ? Text('-', style: _bigNumberStyle(scheme.onSurface))
                    : TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: aqi),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOut,
                        builder: (context, value, _) => Text(
                          '$value',
                          style: _bigNumberStyle(scheme.onSurface),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AQI',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.outline,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: aqiColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        data.category,
                        style: textTheme.labelMedium?.copyWith(
                          color: pillText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AqiScaleBar(aqi: aqi),
        const SizedBox(height: 24),
        // Saran kesehatan bergaya blockquote
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3, color: aqiColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(data.healthAdvice, style: textTheme.bodyLarge),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // IntrinsicHeight: tinggi tile sama tanpa tinggi tak terbatas di area scroll
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PollutantTile(
                  label: 'Polutan dominan',
                  value: data.dominantPollutantLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PollutantTile(
                  label: 'PM2.5',
                  value: _fmt(data.pm25),
                  unit: data.pm25 == null ? null : data.pmUnit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PollutantTile(
                  label: 'PM10',
                  value: _fmt(data.pm10),
                  unit: data.pm10 == null ? null : data.pmUnit,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          data.source == 'Open-Meteo'
              ? 'Sumber: ${data.source} · data model, tidak ada stasiun WAQI di kota ini'
              : 'Sumber: ${data.source}',
          style: textTheme.bodySmall?.copyWith(color: scheme.outline),
        ),
      ],
    );
  }

  TextStyle _bigNumberStyle(Color color) => TextStyle(
        fontSize: 96,
        fontWeight: FontWeight.w800,
        letterSpacing: -4,
        height: 1,
        color: color,
      );
}

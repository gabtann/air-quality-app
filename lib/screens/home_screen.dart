import 'package:flutter/material.dart';

import '../models/air_quality.dart';
import '../services/air_quality_service.dart';
import '../services/storage_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  final _airQualityService = AirQualityService();
  final _storageService = StorageService();

  // Future disimpan di state, bukan dibuat di build()
  Future<AirQuality>? _futureAirQuality;
  String _lastSearchedCity = '';

  @override
  void initState() {
    super.initState();
    _loadLastCity();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Muat kota terakhir dari penyimpanan lalu langsung cari
  Future<void> _loadLastCity() async {
    final city = await _storageService.getLastCity();
    if (!mounted || city == null || city.isEmpty) return;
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

  // Simpan kota hanya kalau fetch berhasil
  Future<AirQuality> _fetchAndSave(String city) async {
    final result = await _airQualityService.fetchByCity(city);
    await _storageService.saveLastCity(city);
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Air Quality App')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                decoration: InputDecoration(
                  labelText: 'Cari kota',
                  hintText: 'Contoh: Jakarta',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: 'Cari',
                    onPressed: () => _search(_controller.text),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FutureBuilder<AirQuality>(
                future: _futureAirQuality,
                builder: (context, snapshot) {
                  if (_futureAirQuality == null) return _buildEmpty(context);
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildLoading();
                  }
                  if (snapshot.hasError) {
                    return _buildError(context, snapshot.error);
                  }
                  if (snapshot.hasData) {
                    return _buildResult(context, snapshot.data!);
                  }
                  return _buildEmpty(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final color = Theme.of(context).colorScheme.outline;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.air, size: 72, color: color),
          const SizedBox(height: 12),
          Text(
            'Cari kota untuk melihat kualitas udara',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Memuat data...'),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, Object? error) {
    final scheme = Theme.of(context).colorScheme;
    final message = error.toString().replaceFirst('Exception: ', '');
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48, color: scheme.onErrorContainer),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: scheme.onErrorContainer),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _search(_lastSearchedCity),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(BuildContext context, AirQuality data) {
    final textTheme = Theme.of(context).textTheme;
    final bg = Color(data.colorValue);
    // Teks gelap untuk background terang, putih untuk background gelap
    final fg = bg.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              data.cityName,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    data.aqi?.toString() ?? '-',
                    style: textTheme.displayLarge?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    data.category,
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium?.copyWith(color: fg),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _infoRow('Polutan dominan', data.dominantPollutantLabel),
            _infoRow('PM2.5', _pmText(data.pm25, data.pmUnit)),
            _infoRow('PM10', _pmText(data.pm10, data.pmUnit)),
            _infoRow('Diperbarui', data.updatedAt ?? '-'),
            _infoRow('Sumber data', data.source),
            if (data.source == 'Open-Meteo')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Data model (tidak ada stasiun WAQI di kota ini)',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Nilai PM + satuan, atau "-" kalau tidak ada
  String _pmText(double? value, String unit) =>
      value == null ? '-' : '$value ($unit)';

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

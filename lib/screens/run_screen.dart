import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:latihan_firebase_mobile/api/api_service.dart';
import 'package:latihan_firebase_mobile/models/run.dart';
import 'package:latihan_firebase_mobile/services/location_service.dart';
import 'package:latihan_firebase_mobile/services/run_tracker.dart';
import 'package:latihan_firebase_mobile/widgets/run_map.dart';

/// [Materi 12] Halaman utama Pelacak Lari:
///   • Siap    → cek izin GPS, tampilkan posisi di peta, tombol Mulai.
///   • Lari    → rekam GPS, update jarak/waktu/pace tiap detik, tombol Jeda & Selesai.
///   • Jeda    → waktu berhenti, GPS diabaikan, tombol Lanjut & Selesai.
///   • Selesai → ringkasan rute + split per km, tombol Simpan / Lanjut Lari / Buang.
class RunScreen extends StatefulWidget {
  const RunScreen({super.key, this.onSaved});

  /// Opsional: dipanggil setelah lari berhasil disimpan (misal untuk refresh Dashboard).
  final VoidCallback? onSaved;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  final _locationService = const LocationService();
  final _tracker = RunTracker();
  final _mapController = MapController();

  LocationAccessStatus? _permissionStatus;
  StreamSubscription<Position>? _posSub;
  Timer? _tickTimer;

  LatLng? _currentLatLng;
  double? _lastAccuracyM;
  String? _startLabel;
  String? _clientId;
  bool _followUser = true;
  bool _loadingGps = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _initLocation() async {
    setState(() => _loadingGps = true);
    final status = await _locationService.ensurePermission();
    if (!mounted) return;
    setState(() => _permissionStatus = status);

    if (status == LocationAccessStatus.granted) {
      final pos = await _locationService.getCurrentPosition();
      if (!mounted) return;
      if (pos != null) {
        final latLng = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _currentLatLng = latLng;
          _lastAccuracyM = pos.accuracy;
        });
        _moveCamera(latLng);
      }
      _startListeningGps();
    }

    if (mounted) setState(() => _loadingGps = false);
  }

  void _startListeningGps() {
    _posSub?.cancel();
    _posSub = _locationService.positionStream().listen((pos) {
      final latLng = LatLng(pos.latitude, pos.longitude);
      final accepted = _tracker.addPosition(
        pos.latitude,
        pos.longitude,
        accuracy: pos.accuracy,
      );

      // Ambil nama lokasi awal sekali saja begitu titik pertama terekam
      if (accepted && _tracker.points.length == 1 && _startLabel == null) {
        _resolveStartLabel(pos.latitude, pos.longitude);
      }

      if (!mounted) return;
      setState(() {
        _currentLatLng = latLng;
        _lastAccuracyM = pos.accuracy;
      });

      if (_followUser && _tracker.status != RunStatus.selesai) {
        _moveCamera(latLng);
      }
    }, onError: (_) {});
  }

  Future<void> _resolveStartLabel(double lat, double lng) async {
    final label = await _locationService.resolveStartLabel(lat, lng);
    if (!mounted || label == null) return;
    setState(() => _startLabel = label);
  }

  void _moveCamera(LatLng target) {
    try {
      _mapController.move(target, _mapController.camera.zoom);
    } catch (_) {
      // Abaikan jika peta belum selesai dirender
    }
  }

  String _generateClientId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final rand = math.Random().nextInt(999999).toString().padLeft(6, '0');
    return 'run-$now-$rand';
  }

  void _startRun() {
    if (_permissionStatus != LocationAccessStatus.granted) {
      _initLocation();
      return;
    }

    _tracker.start();
    _startLabel = null;
    _clientId = _generateClientId();
    _followUser = true;

    // Masukkan posisi terakhir sebagai titik awal jika sudah tersedia
    if (_currentLatLng != null) {
      final acc = _lastAccuracyM ?? 0;
      if (_tracker.addPosition(
        _currentLatLng!.latitude,
        _currentLatLng!.longitude,
        accuracy: acc,
      )) {
        _resolveStartLabel(_currentLatLng!.latitude, _currentLatLng!.longitude);
      }
    }

    _startTicker();
    setState(() {});
  }

  void _pauseRun() {
    _tracker.pause();
    _tickTimer?.cancel();
    setState(() {});
  }

  void _resumeRun() {
    _tracker.resume();
    _followUser = true;
    _startTicker();
    setState(() {});
  }

  void _finishRun() {
    _tracker.finish();
    _tickTimer?.cancel();
    setState(() {});
  }

  void _startTicker() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _tracker.status == RunStatus.lari) {
        setState(() {});
      }
    });
  }

  Future<void> _confirmDiscard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buang sesi lari?'),
        content: const Text(
          'Data lari yang belum disimpan akan hilang permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      _tickTimer?.cancel();
      _tracker.reset();
      _startLabel = null;
      _clientId = null;
      setState(() {});
    }
  }

  Future<void> _saveRun() async {
    if (!_tracker.canSave || _saving) return;

    setState(() => _saving = true);
    try {
      final newRun = _tracker.toNewRun(
        clientId: _clientId ?? _generateClientId(),
        startLabel: _startLabel,
      );
      await ApiService.saveRun(newRun);
      if (!mounted) return;

      widget.onSaved?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lari berhasil disimpan ke server!')),
      );

      _tracker.reset();
      _startLabel = null;
      _clientId = null;
      setState(() {});
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan lari: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _handleBackPress() async {
    if (_tracker.status == RunStatus.siap) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari pelacak lari?'),
        content: const Text(
          'Sesi lari sedang berjalan/belum disimpan. Jika keluar, data ini akan dibuang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tetap di sini'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  @override
  Widget build(BuildContext context) {
    final isSelesai = _tracker.status == RunStatus.selesai;

    return PopScope(
      canPop: _tracker.status == RunStatus.siap,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _handleBackPress() && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(isSelesai ? 'Ringkasan Lari' : 'Pelacak Lari'),
          actions: [
            if (!isSelesai && _permissionStatus == LocationAccessStatus.granted)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _GpsBadge(
                  loading: _loadingGps,
                  accuracyM: _lastAccuracyM,
                ),
              ),
          ],
        ),
        body: isSelesai ? _buildSummaryBody() : _buildTrackingBody(),
      ),
    );
  }

  Widget _buildTrackingBody() {
    final status = _tracker.status;
    return Column(
      children: [
        if (_permissionStatus != null &&
            _permissionStatus != LocationAccessStatus.granted)
          _PermissionBanner(
            status: _permissionStatus!,
            onRetry: _initLocation,
            onOpenSettings: () async {
              if (_permissionStatus == LocationAccessStatus.serviceDisabled) {
                await _locationService.openLocationSettings();
              } else {
                await _locationService.openAppSettings();
              }
            },
          ),

        // Area Peta
        Expanded(
          child: Stack(
            children: [
              RunMap(
                points: _tracker.points,
                kmMarkers: _tracker.kmMarkers,
                currentPosition: _currentLatLng,
                mapController: _mapController,
              ),
              if (_currentLatLng != null)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: FloatingActionButton.small(
                    heroTag: 'recenter_gps',
                    onPressed: () {
                      setState(() => _followUser = true);
                      _moveCamera(_currentLatLng!);
                    },
                    child: const Icon(Icons.my_location),
                  ),
                ),
            ],
          ),
        ),

        // Panel Metrik & Tombol Kontrol
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status == RunStatus.jeda)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'DIJEDA',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),

              // Jarak utama
              Text(
                formatJarak(_tracker.distanceM),
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'KILOMETER',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(letterSpacing: 1.5, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // Durasi, Pace Rata-rata, Pace Kini
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _MetricTile(
                    label: 'Waktu',
                    value: formatDurasi(_tracker.elapsedS),
                  ),
                  _MetricTile(
                    label: 'Pace Rata-rata',
                    value: '${formatPace(_tracker.avgPaceS)} /km',
                  ),
                  _MetricTile(
                    label: 'Pace Kini',
                    value: '${formatPace(_tracker.currentPaceS)} /km',
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Tombol aksi sesuai status
              if (status == RunStatus.siap)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _startRun,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text(
                      'MULAI LARI',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              else if (status == RunStatus.lari)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton.tonalIcon(
                          onPressed: _pauseRun,
                          icon: const Icon(Icons.pause),
                          label: const Text('Jeda'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade600,
                          ),
                          onPressed: _finishRun,
                          icon: const Icon(Icons.stop),
                          label: const Text('Selesai'),
                        ),
                      ),
                    ),
                  ],
                )
              else if (status == RunStatus.jeda)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _resumeRun,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Lanjut'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade600,
                          ),
                          onPressed: _finishRun,
                          icon: const Icon(Icons.stop),
                          label: const Text('Selesai'),
                        ),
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

  Widget _buildSummaryBody() {
    final splits = _tracker.allSplits;
    final canSave = _tracker.canSave;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Peta Rute Lengkap
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 240,
            child: RunMap(
              points: _tracker.points,
              kmMarkers: _tracker.kmMarkers,
              fitRoute: true,
              showEndMarker: true,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Info Waktu & Lokasi
        if (_tracker.startedAt != null)
          Text(
            '${formatTanggalLari(_tracker.startedAt!)} • ${formatJam(_tracker.startedAt!)}',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: Colors.grey.shade600),
          ),
        if (_startLabel != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.place, size: 16, color: Colors.deepOrange),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _startLabel!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),

        // Kartu Statistik Utama
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _MetricTile(
                  label: 'Jarak',
                  value: '${formatJarak(_tracker.distanceM)} km',
                ),
                _MetricTile(
                  label: 'Durasi',
                  value: formatDurasi(_tracker.elapsedS),
                ),
                _MetricTile(
                  label: 'Pace',
                  value: '${formatPace(_tracker.avgPaceS)} /km',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Pesan jika jarak terlalu pendek untuk disimpan
        if (!canSave)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Jarak lari minimal 10 meter dan 2 titik GPS agar bisa disimpan.',
                  ),
                ),
              ],
            ),
          ),

        // Daftar Split per Kilometer
        if (splits.isNotEmpty) ...[
          Text(
            'Split per Kilometer',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < splits.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text(
                        '${splits[i].km}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    title: Text(
                      splits[i].isPartial
                          ? 'KM ${splits[i].km} (${splits[i].distanceM} m)'
                          : 'KM ${splits[i].km}',
                    ),
                    trailing: Text(
                      '${formatPace(splits[i].paceS)} /km',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Tombol Simpan
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            onPressed: canSave && !_saving ? _saveRun : null,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cloud_upload),
            label: Text(_saving ? 'Menyimpan...' : 'Simpan Lari'),
          ),
        ),
        const SizedBox(height: 10),

        // Tombol Lanjut Lari & Buang
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _saving ? null : _resumeRun,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Lanjut Lari'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: _saving ? null : _confirmDiscard,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Buang'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

class _GpsBadge extends StatelessWidget {
  const _GpsBadge({required this.loading, required this.accuracyM});

  final bool loading;
  final double? accuracyM;

  @override
  Widget build(BuildContext context) {
    final good = accuracyM != null && accuracyM! <= RunTracker.maxAccuracyM;
    final color = loading
        ? Colors.grey
        : good
        ? Colors.green
        : Colors.orange;
    final label = loading
        ? 'Mencari GPS...'
        : accuracyM == null
        ? 'GPS Siap'
        : 'GPS ±${accuracyM!.round()}m';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.gps_fixed, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({
    required this.status,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final LocationAccessStatus status;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final msg = switch (status) {
      LocationAccessStatus.serviceDisabled =>
        'GPS HP mati. Nyalakan lokasi untuk mulai melacak lari.',
      LocationAccessStatus.denied =>
        'Izin lokasi dibutuhkan untuk merekam rute lari.',
      LocationAccessStatus.deniedForever =>
        'Izin lokasi ditolak permanen. Aktifkan di Pengaturan aplikasi.',
      LocationAccessStatus.granted => '',
    };

    return Material(
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.location_off, color: Colors.deepOrange),
            const SizedBox(width: 10),
            Expanded(child: Text(msg, style: const TextStyle(fontSize: 13))),
            TextButton(
              onPressed: status == LocationAccessStatus.denied
                  ? onRetry
                  : onOpenSettings,
              child: Text(
                status == LocationAccessStatus.denied
                    ? 'Izinkan'
                    : 'Pengaturan',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

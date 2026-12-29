import 'package:flutter/material.dart';
import 'package:latihan_firebase_mobile/api/api_service.dart';
import 'package:latihan_firebase_mobile/models/run.dart';
import 'package:latihan_firebase_mobile/services/run_tracker.dart';
import 'package:latihan_firebase_mobile/widgets/run_map.dart';

/// [Materi 12] Halaman Detail satu sesi lari:
/// menampilkan peta rute lengkap (semua titik GPS + marker km), statistik,
/// daftar split per km, dan tombol hapus.
class RunDetailScreen extends StatefulWidget {
  const RunDetailScreen({super.key, required this.runId, this.summary});

  final int runId;
  final RunSummary? summary;

  @override
  State<RunDetailScreen> createState() => _RunDetailScreenState();
}

class _RunDetailScreenState extends State<RunDetailScreen> {
  RunDetail? _detail;
  bool _loading = true;
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ApiService.getRunDetail(widget.runId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat detail lari: $e';
        _loading = false;
      });
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus riwayat lari?'),
        content: const Text('Data lari ini akan dihapus permanen dari server.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ApiService.deleteRun(widget.runId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Riwayat lari berhasil dihapus')),
      );
      Navigator.pop(
        context,
        true,
      ); // true = beri tahu halaman Riwayat untuk refresh
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus lari: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _detail ?? widget.summary;
    final points =
        _detail?.points ?? widget.summary?.preview ?? const <RunPoint>[];
    final kmMarkers = _detail != null
        ? RunTracker.kmMarkersOf(_detail!.points)
        : const <RunPoint>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Lari'),
        actions: [
          IconButton(
            tooltip: 'Hapus',
            onPressed: _deleting ? null : _confirmDelete,
            icon: _deleting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: _loading && data == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && data == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _loadDetail,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadDetail,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Peta Rute
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 260,
                      child: Stack(
                        children: [
                          RunMap(
                            key: ValueKey('${widget.runId}-${points.length}'),
                            points: points,
                            kmMarkers: kmMarkers,
                            fitRoute: true,
                            showEndMarker: true,
                          ),
                          if (_loading)
                            const Positioned(
                              top: 10,
                              right: 10,
                              child: Card(
                                child: Padding(
                                  padding: EdgeInsets.all(8),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tanggal & Jam
                  Text(
                    '${formatTanggalLari(data!.startedAt)} • ${formatJam(data.startedAt)} - ${formatJam(data.finishedAt)}',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: Colors.grey.shade600),
                  ),
                  if (data.startLabel != null &&
                      data.startLabel!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.place,
                          size: 16,
                          color: Colors.deepOrange,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            data.startLabel!,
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
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _DetailMetric(
                            label: 'Jarak',
                            value: '${formatJarak(data.distanceM)} km',
                          ),
                          _DetailMetric(
                            label: 'Durasi',
                            value: formatDurasi(data.durationS),
                          ),
                          _DetailMetric(
                            label: 'Pace',
                            value: '${formatPace(data.avgPaceS)} /km',
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ],

                  // Daftar Split per Kilometer
                  if (data.splits.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Split per Kilometer',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < data.splits.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 14,
                                child: Text(
                                  '${data.splits[i].km}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              title: Text(
                                data.splits[i].isPartial
                                    ? 'KM ${data.splits[i].km} (${data.splits[i].distanceM} m)'
                                    : 'KM ${data.splits[i].km}',
                              ),
                              subtitle: Text(
                                'Durasi ${formatDurasi(data.splits[i].durationS)}',
                              ),
                              trailing: Text(
                                '${formatPace(data.splits[i].paceS)} /km',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({required this.label, required this.value});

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

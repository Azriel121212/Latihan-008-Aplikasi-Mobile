import 'package:flutter/material.dart';
import 'package:latihan_firebase_mobile/api/api_service.dart';
import 'package:latihan_firebase_mobile/models/run.dart';
import 'package:latihan_firebase_mobile/screens/run_detail_screen.dart';
import 'package:latihan_firebase_mobile/screens/run_screen.dart';
import 'package:latihan_firebase_mobile/widgets/run_map.dart';

/// [Materi 12] Halaman Riwayat Lari:
/// menampilkan ringkasan total lari user, daftar sesi lari dengan preview rute,
/// pagination ("Muat lebih banyak"), serta navigasi ke Detail & Pelacak Lari.
class RunHistoryScreen extends StatefulWidget {
  const RunHistoryScreen({super.key});

  @override
  State<RunHistoryScreen> createState() => _RunHistoryScreenState();
}

class _RunHistoryScreenState extends State<RunHistoryScreen> {
  final List<RunSummary> _items = [];
  RunTotals _totals = const RunTotals();
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ApiService.getRuns();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _totals = page.totals;
        _hasMore = page.hasMore;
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
        _error = 'Gagal memuat riwayat lari: $e';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _items.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ApiService.getRuns(beforeId: _items.last.id);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _totals = page.totals;
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat data tambahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openTracker() async {
    var saved = false;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RunScreen(onSaved: () => saved = true)),
    );
    if (saved && mounted) {
      _loadInitial();
    }
  }

  Future<void> _openDetail(RunSummary item) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RunDetailScreen(runId: item.id, summary: item),
      ),
    );
    if (deleted == true && mounted) {
      _loadInitial();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Lari')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openTracker,
        icon: const Icon(Icons.directions_run),
        label: const Text('Mulai Lari'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _items.isEmpty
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
                      onPressed: _loadInitial,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadInitial,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  _TotalsHeader(totals: _totals),
                  const SizedBox(height: 16),
                  if (_items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        children: [
                          Icon(
                            Icons.directions_run,
                            size: 56,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada riwayat lari',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tekan tombol Mulai Lari untuk merekam sesi pertamamu.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    for (final item in _items)
                      _RunHistoryCard(
                        item: item,
                        onTap: () => _openDetail(item),
                      ),
                    if (_hasMore)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: _loadingMore ? null : _loadMore,
                            child: _loadingMore
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Muat lebih banyak'),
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

class _TotalsHeader extends StatelessWidget {
  const _TotalsHeader({required this.totals});

  final RunTotals totals;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer.withValues(alpha: 0.45),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan Lari',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _TotalStat(
                  label: 'Total Jarak',
                  value: '${formatJarak(totals.totalDistanceM)} km',
                ),
                _TotalStat(
                  label: 'Minggu Ini',
                  value: '${formatJarak(totals.weekDistanceM)} km',
                ),
                _TotalStat(label: 'Sesi', value: '${totals.totalRuns}x'),
                _TotalStat(
                  label: 'Terjauh',
                  value: '${formatJarak(totals.longestDistanceM)} km',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalStat extends StatelessWidget {
  const _TotalStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
              ?.copyWith(color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

class _RunHistoryCard extends StatelessWidget {
  const _RunHistoryCard({required this.item, required this.onTap});

  final RunSummary item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              RunRoutePreview(points: item.preview, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatTanggalLari(item.startedAt)} • ${formatJam(item.startedAt)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatJarak(item.distanceM)} km',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDurasi(item.durationS)}  •  ${formatPace(item.avgPaceS)} /km',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (item.startLabel != null &&
                        item.startLabel!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.startLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: Colors.grey.shade600),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

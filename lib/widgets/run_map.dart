import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:latihan_firebase_mobile/models/run.dart';

/// [Materi 12] Widget peta rute lari (OpenStreetMap via flutter_map)
/// + preview rute mini untuk kartu daftar Riwayat.
class RunMap extends StatelessWidget {
  const RunMap({
    super.key,
    required this.points,
    this.kmMarkers = const [],
    this.currentPosition,
    this.mapController,
    this.fitRoute = false,
    this.interactive = true,
    this.showEndMarker = false,
  });

  final List<RunPoint> points;
  final List<RunPoint> kmMarkers;
  final LatLng? currentPosition;
  final MapController? mapController;
  final bool fitRoute;
  final bool interactive;
  final bool showEndMarker;

  // Titik awal default jika GPS belum terkunci (Tangerang / Jabodetabek)
  static const _defaultCenter = LatLng(-6.1783, 106.6319);

  @override
  Widget build(BuildContext context) {
    final latLngs = points.map((p) => LatLng(p.lat, p.lng)).toList();
    final center =
        currentPosition ?? (latLngs.isNotEmpty ? latLngs.last : _defaultCenter);

    CameraFit? cameraFit;
    if (fitRoute && latLngs.length >= 2) {
      final bounds = LatLngBounds.fromPoints(latLngs);
      if (bounds.north != bounds.south || bounds.east != bounds.west) {
        cameraFit = CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(36),
          maxZoom: 17,
        );
      }
    }

    final markers = <Marker>[
      // Marker titik mulai (hijau)
      if (latLngs.isNotEmpty)
        Marker(
          point: latLngs.first,
          width: 18,
          height: 18,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.green.shade600,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 4),
              ],
            ),
          ),
        ),

      // Marker tiap kilometer (bulatan bernomor 1, 2, 3, ...)
      for (var i = 0; i < kmMarkers.length; i++)
        Marker(
          point: LatLng(kmMarkers[i].lat, kmMarkers[i].lng),
          width: 24,
          height: 24,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black87,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Text(
              '${i + 1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

      // Marker titik finish (merah) untuk halaman detail/ringkasan
      if (showEndMarker && latLngs.length >= 2)
        Marker(
          point: latLngs.last,
          width: 20,
          height: 20,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.red.shade600,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 4),
              ],
            ),
          ),
        ),

      // Marker posisi pelari saat ini (biru)
      if (!showEndMarker && currentPosition != null)
        Marker(
          point: currentPosition!,
          width: 26,
          height: 26,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.blue.shade600,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
            ),
          ),
        ),
    ];

    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 16.5,
        initialCameraFit: cameraFit,
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.latihan_firebase_mobile',
        ),
        if (latLngs.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: latLngs,
                strokeWidth: 5,
                color: Colors.deepOrange,
              ),
            ],
          ),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
        const RichAttributionWidget(
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }
}

/// Preview garis rute ringan (tanpa memuat tile peta) untuk kartu daftar Riwayat.
class RunRoutePreview extends StatelessWidget {
  const RunRoutePreview({super.key, required this.points, this.size = 64});

  final List<RunPoint> points;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: points.length < 2
          ? Icon(Icons.directions_run, color: scheme.primary)
          : CustomPaint(
              painter: _RoutePreviewPainter(
                points: points,
                color: scheme.primary,
              ),
            ),
    );
  }
}

class _RoutePreviewPainter extends CustomPainter {
  _RoutePreviewPainter({required this.points, required this.color});

  final List<RunPoint> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 10.0;
    var minLat = points.first.lat, maxLat = points.first.lat;
    var minLng = points.first.lng, maxLng = points.first.lng;

    for (final p in points) {
      minLat = math.min(minLat, p.lat);
      maxLat = math.max(maxLat, p.lat);
      minLng = math.min(minLng, p.lng);
      maxLng = math.max(maxLng, p.lng);
    }

    final spanLat = maxLat - minLat;
    final spanLng = maxLng - minLng;
    final span = math.max(spanLat, spanLng);
    final usableW = size.width - pad * 2;
    final usableH = size.height - pad * 2;

    Offset toOffset(RunPoint p) {
      if (span == 0) return Offset(size.width / 2, size.height / 2);
      final dx = (p.lng - minLng) / span;
      final dy = (maxLat - p.lat) / span;
      final offsetX = (usableW - (spanLng / span) * usableW) / 2;
      final offsetY = (usableH - (spanLat / span) * usableH) / 2;
      return Offset(pad + offsetX + dx * usableW, pad + offsetY + dy * usableH);
    }

    final path = Path();
    final first = toOffset(points.first);
    path.moveTo(first.dx, first.dy);
    for (var i = 1; i < points.length; i++) {
      final pt = toOffset(points[i]);
      path.lineTo(pt.dx, pt.dy);
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
    canvas.drawCircle(first, 3, Paint()..color = Colors.green.shade600);
    canvas.drawCircle(
      toOffset(points.last),
      3,
      Paint()..color = Colors.red.shade600,
    );
  }

  @override
  bool shouldRepaint(covariant _RoutePreviewPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}

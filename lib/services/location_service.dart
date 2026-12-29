import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// [Materi 12] Pembungkus plugin GPS (geolocator) & alamat (geocoding).
///
/// Tugasnya:
///   1. Memastikan GPS menyala & izin lokasi diberikan.
///   2. Mengambil posisi awal dan aliran (stream) titik GPS selama berlari,
///      termasuk foreground notification Android agar GPS tetap jalan saat layar mati.
///   3. Mengubah koordinat titik awal menjadi nama jalan/daerah (reverse geocoding).
enum LocationAccessStatus { granted, serviceDisabled, denied, deniedForever }

class LocationService {
  const LocationService();

  /// Cek apakah GPS nyala dan izin lokasi sudah diberikan.
  /// Jika belum diizinkan, otomatis meminta izin ke user.
  Future<LocationAccessStatus> ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return LocationAccessStatus.denied;
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationAccessStatus.deniedForever;
    }
    return LocationAccessStatus.granted;
  }

  /// Buka pengaturan GPS HP (jika GPS mati).
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// Buka pengaturan izin aplikasi (jika izin ditolak permanen).
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Ambil satu posisi GPS saat ini (untuk memusatkan peta sebelum Start).
  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return Geolocator.getLastKnownPosition();
    }
  }

  /// Stream titik GPS selama lari.
  /// Di Android memakai Foreground Service + Wake Lock agar tetap merekam saat layar mati.
  Stream<Position> positionStream() {
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 3,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Sedang melacak lari',
          notificationText: 'GPS aktif merekam jalur larimu',
          enableWakeLock: true,
        ),
      );
    } else {
      settings = const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 3,
      );
    }
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  /// Ubah koordinat awal menjadi label lokasi singkat (contoh: "Jl. Anggrek, Karawaci").
  /// Mengembalikan null jika offline atau geocoding gagal (tidak memblokir simpan lari).
  Future<String?> resolveStartLabel(double lat, double lng) async {
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) return null;
      final p = placemarks.first;
      final parts = <String>[
        if ((p.street ?? '').trim().isNotEmpty) p.street!.trim(),
        if ((p.subLocality ?? '').trim().isNotEmpty)
          p.subLocality!.trim()
        else if ((p.locality ?? '').trim().isNotEmpty)
          p.locality!.trim(),
      ];
      if (parts.isEmpty) return null;
      final label = parts.join(', ');
      return label.length > 150 ? label.substring(0, 150) : label;
    } catch (_) {
      return null;
    }
  }
}

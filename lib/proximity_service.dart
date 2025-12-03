// lib/proximity_service.dart
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'note.dart';
import 'places_service.dart';

class ProximityService {
  final PlacesService placesService;

  // Ventana mínima entre consultas (5 minutos)
  final Duration minInterval = const Duration(minutes: 5);
  DateTime? _lastQueryAt;

  ProximityService({required this.placesService});

  Future<void> initNotifications() async {
    // noop; las locales se inician en NotificationsService (Android)
  }

  Future<Position?> _getPosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      ).timeout(const Duration(seconds: 5)); // timeout para evitar “cuelgue”
    } catch (e) {
      if (kDebugMode) print('Geolocator error: $e');
      return null;
    }
  }

  /// Lee categorías de notas activas y consulta PlacesService.
  /// Respeta una ventana mínima de 5 minutos entre consultas, a menos que `force` sea true.
  Future<void> refreshPOIsAndGeofences(
    String uid,
    List<Note> notes, {
    bool force = false, // <--- AQUI el parámetro nombrado
  }) async {
    final now = DateTime.now();
    if (!force && _lastQueryAt != null) {
      final since = now.difference(_lastQueryAt!);
      if (since < minInterval) {
        if (kDebugMode) {
          print('⏱️ Proximity: saltando (última consulta hace ${since.inSeconds}s)');
        }
        return;
      }
    }

    final active = notes.where((n) => n.active).toList();
    if (active.isEmpty) return;

    final pos = await _getPosition();
    if (pos == null) return;

    final Set<String> cats = {};
    for (final n in active) {
      cats.addAll(n.categories);
    }

    final places = await placesService.searchNearby(
      lat: pos.latitude,
      lng: pos.longitude,
      categories: cats.toList(),
    );

    _lastQueryAt = now;

    if (kDebugMode) {
      print('🛰️ Proximity: ${places.length} lugares para categorías $cats @ ${pos.latitude},${pos.longitude}');
    }
  }
}

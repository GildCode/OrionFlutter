// lib/places_service.dart

class Place {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final List<String> categories;

  Place({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.categories,
  });
}

/// Servicio de lugares (stub). Puedes conectar OSM/Google luego.
/// Lo importante es que exista el tipo para que compile el resto.
class PlacesService {
  /// provider: "osm" | "google" (solo informativo por ahora)
  final String provider;
  final String? apiKey;

  PlacesService({required this.provider, this.apiKey});

  /// Busca lugares cercanos por categorías. (Implementación vacía por ahora)
  Future<List<Place>> searchNearby({
    required double lat,
    required double lng,
    required List<String> categories,
  }) async {
    // TODO: implementar llamada real a OSM/Google si quieres.
    return <Place>[];
  }
}

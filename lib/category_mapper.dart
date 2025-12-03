import 'dart:core';

class CategoryMapper {
  /// Mapeo simple de categorías a partir del texto (palabras clave).
  static List<String> inferCategories(String text) {
    final t = text.toLowerCase();
    bool any(List<String> words) => words.any((w) => t.contains(w));

    if (any(["arroz","leche","pan","frijol","aceite","azúcar","sal","huevo","papas","papa"])) {
      return ["supermarket","grocery"];
    }
    if (any(["pila","pilas","bateria","batería","aaa","aa"])) {
      return ["electronics_store","hardware_store","supermarket"];
    }
    if (any(["shampoo","jabón","cepillo","desodorante"])) {
      return ["pharmacy","drugstore","supermarket"];
    }
    if (any(["cable","usb","cargador","adaptador"])) {
      return ["electronics_store","mobile_phone_store"];
    }
    return ["supermarket"];
  }

  /// Genera etiquetas (tags) limpias a partir del título.
  static final Set<String> _stop = {
    // ES básicos
    'a','al','algo','ante','antes','como','con','contra','cual','cuando','de','del','desde','donde',
    'el','ella','ellas','ellos','en','entre','era','eran','eres','es','esa','esas','ese','eso',
    'esta','estaba','estamos','estan','estar','este','estos','ha','hace','hacen','hacer','hacia',
    'han','has','hasta','hay','la','las','le','les','lo','los','mas','me','mi','mis','mientras',
    'muy','nada','ni','no','nos','nosotros','o','otra','otras','otro','otros','para','pero','poco',
    'por','porque','que','quien','quienes','se','ser','si','sin','sobre','su','sus','tal','tambien',
    'tanto','te','ti','tiene','tienen','tu','tus','un','una','uno','y','ya',
    // EN básicos
    'an','the','and','or','but','for','to','of','in','on','at','by','from','with','without',
    'about','as','is','are','was','were','be','been','being','this','that','these','those','it','its',
    'into','over','under','again','then','there','here','so','very','just','too'
  };

  static String _stripAccents(String s) {
    const map = {
      'á':'a','é':'e','í':'i','ó':'o','ú':'u','ü':'u','ñ':'n',
      'Á':'a','É':'e','Í':'i','Ó':'o','Ú':'u','Ü':'u','Ñ':'n',
    };
    final sb = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  static List<String> inferTags(String text, {int maxTags = 5}) {
    if (text.trim().isEmpty) return const [];
    final cleaned = _stripAccents(text.toLowerCase())
        .replaceAll(RegExp(r"[^\p{L}\p{N}\s#]+", unicode: true), " ");
    final raw = cleaned.split(RegExp(r"\s+")).where((w) => w.isNotEmpty);

    final filtered = <String>{};
    for (final w in raw) {
      if (_stop.contains(w)) continue;
      if (RegExp(r"^\d+$").hasMatch(w)) continue; // sólo números
      if (w.length < 3) continue;
      filtered.add(w);
      if (filtered.length >= maxTags) break;
    }
    if (filtered.isEmpty) {
      final t = _stripAccents(text.trim().toLowerCase());
      return [t];
    }
    return filtered.toList(growable: false);
  }
}

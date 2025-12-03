// lib/home_screen.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

// Local imports using package: to avoid duplicate-library problems on web
import 'package:orionflutter/auth_service.dart';
import 'package:orionflutter/note.dart';
import 'package:orionflutter/category_mapper.dart';
import 'package:orionflutter/places_service.dart';
import 'package:orionflutter/proximity_service.dart';
import 'package:orionflutter/notifications_service.dart';
import 'package:orionflutter/tag.dart';
import 'package:orionflutter/tag_service.dart';
import 'package:orionflutter/rating_service.dart';
import 'package:orionflutter/rating_dialog.dart';
import 'package:orionflutter/dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final String uid;
  late final CollectionReference _notesCollection;
  late final ProximityService proximity;

  List<Note> _currentNotes = [];
  List<Tag> _allTags = [];

  Timer? _refreshDebounce;
  void _scheduleProximityRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 800), () {
      proximity.refreshPOIsAndGeofences(uid, _currentNotes);
    });
  }

  @override
  void initState() {
    super.initState();

    uid = AuthService.currentUser!.uid;
    _notesCollection = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notes');

    proximity = ProximityService(placesService: PlacesService(provider: "osm"));

    if (!kIsWeb) {
      NotificationsService.init();
      proximity.initNotifications();
    }
    _scheduleInitialRefresh();

    TagService.watchAll(uid).listen((tags) {
      if (!mounted) return;
      setState(() {
        _allTags = tags;
      });
    });
  }

  Future<void> _scheduleInitialRefresh() async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (_currentNotes.isNotEmpty) {
      _scheduleProximityRefresh();
    }
  }

  // ========= Cerrar sesión =========
  Future<void> _signOut() async {
    try {
      await AuthService.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
    }
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  // ========= Finalizar nota con calificación (guarda rating y BORRA la nota) =========
  Future<void> _completeNoteWithRating(Note note) async {
    await showDialog(
      context: context,
      builder: (context) => RatingDialog(
        noteId: note.id,
        noteTitle: note.title,
        tags: note.tags ?? [],
        categories: note.categories,
        onRate: (usefulness, accuracy) async {
          try {
            // 1) Guardar la calificación en la colección del usuario y en global_ratings
            await RatingService.saveUserRating(
              uid: uid,
              noteId: note.id,
              noteTitle: note.title,
              usefulness: usefulness,
              accuracy: accuracy,
              tags: note.tags ?? [],
              categories: note.categories,
            );

            // 2) Borrar la nota del usuario (si la calificación se guardó correctamente)
            await _notesCollection.doc(note.id).delete();

            // 3) Refrescar registros de proximidad/geofences
            _scheduleProximityRefresh();

            // 4) Notificar al usuario
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('¡Nota finalizada, borrada y calificada!'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.green.shade800,
              ),
            );
          } catch (e) {
            debugPrint('Error guardando calificación o borrando nota: $e');
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Error al guardar la calificación. Intenta de nuevo.'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.redAccent,
              ),
            );
          }
        },
      ),
    );
  }

  // ========= Mostrar diálogo de calificación (para notas ya completadas) =========
  // Nota: si eliminas notas al calificarlas, probablemente no llames mucho a esto,
  // pero lo dejamos por si quieres calificar algo desde historial.
  Future<void> _showRatingDialog(Note note) async {
    await showDialog(
      context: context,
      builder: (context) => RatingDialog(
        noteId: note.id,
        noteTitle: note.title,
        tags: note.tags ?? [],
        categories: note.categories,
        onRate: (usefulness, accuracy) async {
          await RatingService.saveUserRating(
            uid: uid,
            noteId: note.id,
            noteTitle: note.title,
            usefulness: usefulness,
            accuracy: accuracy,
            tags: note.tags ?? [],
            categories: note.categories,
          );

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('¡Gracias por tu calificación!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.grey.shade800,
            ),
          );
        },
      ),
    );
  }

  // ========= Añadir etiqueta a una nota =========
  Future<void> _addTagToNote(Note note) async {
    String input = '';
    Tag? chosen;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: const Text('Añadir etiqueta', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Ej: market, farmacia, ferretería...',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                  onChanged: (v) => input = v,
                ),
                const SizedBox(height: 12),
                if (_allTags.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      primary: false,
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      itemCount: _allTags.length,
                      itemBuilder: (_, i) {
                        final t = _allTags[i];
                        return ListTile(
                          dense: true,
                          title: Text('#${t.name}', style: const TextStyle(color: Colors.white)),
                          subtitle: t.categories.isEmpty
                              ? null
                              : Text(
                                  t.categories.join(', '),
                                  style: TextStyle(color: Colors.grey.shade400),
                                ),
                          onTap: () {
                            chosen = t;
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFffc40c)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Guardar', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );

    if (chosen == null && input.trim().isEmpty) return;

    final tag = chosen ??
        await TagService.ensureTag(
          uid: uid,
          name: input,
          categories: CategoryMapper.inferCategories(input),
        );

    await _notesCollection.doc(note.id).update({
      'tags': FieldValue.arrayUnion([tag.name]),
      'categories': FieldValue.arrayUnion(tag.categories),
    });

    TagService.bumpUsage(uid, tag.id);
    _scheduleProximityRefresh();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Etiqueta #${tag.name} añadida'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.grey.shade800,
      ),
    );
  }

  // ========= Notas =========
  Future<Map<String, double>> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        permission = await Geolocator.requestPermission();
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );
      return {'lat': position.latitude, 'lng': position.longitude};
    } catch (e) {
      debugPrint("❌ Error obteniendo ubicación: $e");
      return {};
    }
  }

  Future<void> _addNote() async {
    final titleController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: const Text("Nueva Nota", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: titleController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Ej: comprar arroz / pilas AAA",
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = titleController.text.trim();
              if (text.isEmpty) return;

              final tags = CategoryMapper.inferTags(text);
              final categories = CategoryMapper.inferCategories(text);
              final location = await _getCurrentLocation();

              await _notesCollection.add({
                'title': text,
                'tags': tags,
                'categories': categories,
                'active': true,
                'completed': false,
                'createdAt': FieldValue.serverTimestamp(),
                'location': location.isEmpty ? null : location,
              });

              if (!mounted) return;
              Navigator.pop(context);
              _scheduleProximityRefresh();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFffc40c)),
            child: const Text("Guardar", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Future<void> _editNote(Note note) async {
    final titleController = TextEditingController(text: note.title);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: const Text("Editar Nota", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: titleController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Escribe tu nota",
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = titleController.text.trim();
              if (text.isEmpty) return;

              final tags = CategoryMapper.inferTags(text);
              final categories = CategoryMapper.inferCategories(text);

              await _notesCollection.doc(note.id).update({
                'title': text,
                'tags': tags,
                'categories': categories,
              });
              if (!mounted) return;
              Navigator.pop(context);
              _scheduleProximityRefresh();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFffc40c)),
            child: const Text("Actualizar", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteNote(Note note) async {
    await _notesCollection.doc(note.id).delete();
    _scheduleProximityRefresh();
  }

  Future<void> _backfillTags() async {
    try {
      final snap = await _notesCollection.get();
      int updated = 0;
      for (final d in snap.docs) {
        final m = d.data() as Map<String, dynamic>;
        final rawTags = m['tags'];
        final hasList = rawTags is List && rawTags.whereType<Object>().isNotEmpty;
        final hasString = rawTags is String && rawTags.trim().isNotEmpty;

        if (!hasList && !hasString) {
          final title = (m['title'] ?? '') as String;
          if (title.trim().isEmpty) continue;

          final tags = CategoryMapper.inferTags(title);
          final cats = (m['categories'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              CategoryMapper.inferCategories(title);

          await _notesCollection.doc(d.id).update({'tags': tags, 'categories': cats});
          updated++;
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tags actualizados en $updated notas'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.grey.shade800,
        ),
      );
      _scheduleProximityRefresh();
    } catch (e) {
      debugPrint('Error migrando tags: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Error al actualizar tags'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Widget _buildMeta(Note note) {
    final created = note.createdAt;
    final cats = note.categories;
    final tags = (note.tags == null || note.tags!.isEmpty)
        ? CategoryMapper.inferTags(note.title)
        : note.tags!;

    Widget chip(String text) => Chip(
          label: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
          backgroundColor: Colors.grey.shade800,
          shape: StadiumBorder(
            side: BorderSide(color: const Color(0xFFffc40c).withOpacity(0.4)),
          ),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Creado: ${created.day}/${created.month}/${created.year}',
            style: TextStyle(color: note.completed ? Colors.green : Colors.grey.shade500)),
        if (note.completed && note.completedAt != null)
          Text('Completado: ${note.completedAt!.day}/${note.completedAt!.month}/${note.completedAt!.year}',
              style: const TextStyle(color: Colors.green)),
        if (cats.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: -8, children: cats.map(chip).toList()),
        ],
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: -8,
            children: tags.map((t) => chip('#$t')).toList(),
          ),
        ],
      ],
    );
  }

  void _showNoteMenu(Note note) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!note.completed) ...[
              ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: const Text('Finalizar nota', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _completeNoteWithRating(note);
                },
              ),
              const Divider(color: Colors.grey),
            ],
            ListTile(
              leading: const Icon(Icons.star, color: Colors.amber),
              title: const Text('Calificar nota', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showRatingDialog(note);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit, color: Color(0xFFffc40c)),
              title: const Text('Editar nota', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _editNote(note);
              },
            ),
            ListTile(
              leading: const Icon(Icons.sell_outlined, color: Color(0xFFffc40c)),
              title: const Text('Añadir etiqueta', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _addTagToNote(note);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Eliminar nota', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _deleteNote(note);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _refreshDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("Tus notas", style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            tooltip: 'Ver dashboard',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DashboardScreen()),
              );
            },
            icon: const Icon(Icons.dashboard, color: Color(0xFFffc40c)),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: Colors.redAccent),
          ),
          if (!kIsWeb)
            IconButton(
              tooltip: 'Probar notificación',
              onPressed: NotificationsService.showTest,
              icon: const Icon(Icons.notifications_active, color: Color(0xFFffc40c)),
            ),
          IconButton(
            tooltip: 'Actualizar tags de notas',
            onPressed: _backfillTags,
            icon: const Icon(Icons.tag, color: Color(0xFFffc40c)),
          ),
          IconButton(
            tooltip: 'Refrescar geofences',
            onPressed: () async {
              await proximity.refreshPOIsAndGeofences(uid, _currentNotes, force: true);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Geofences refrescadas'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: Colors.grey.shade800,
                ),
              );
            },
            icon: const Icon(Icons.my_location, color: Color(0xFFffc40c)),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _notesCollection.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text('Crea tu primera nota con +',
                  style: TextStyle(color: Colors.grey.shade400)),
            );
          }

          final notes = docs
              .map((d) => Note.fromMap(d.id, d.data() as Map<String, dynamic>))
              .toList();

          _currentNotes = notes;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            itemBuilder: (_, i) {
              final n = notes[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: n.completed
                        ? Colors.green.withOpacity(0.4)
                        : const Color(0xFFffc40c).withOpacity(0.2),
                  ),
                ),
                child: ListTile(
                  leading: n.completed
                      ? const Icon(Icons.check_circle, color: Colors.green, size: 30)
                      : IconButton(
                          icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                          onPressed: () => _completeNoteWithRating(n),
                          tooltip: 'Finalizar nota',
                        ),
                  title: Text(n.title,
                      style: TextStyle(
                          color: Colors.white,
                          decoration: n.completed ? TextDecoration.lineThrough : TextDecoration.none)),
                  subtitle: _buildMeta(n),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!n.completed)
                        Switch(
                          value: n.active,
                          onChanged: (val) async {
                            await _notesCollection.doc(n.id).update({'active': val});
                            _scheduleProximityRefresh();
                          },
                          activeThumbColor: const Color(0xFFffc40c),
                        ),
                      IconButton(
                        onPressed: () => _showNoteMenu(n),
                        icon: const Icon(Icons.more_vert, color: Color(0xFFffc40c)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFffc40c),
        onPressed: _addNote,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }
}

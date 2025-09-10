import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:orionflutter/auth_service.dart';
import 'package:orionflutter/note.dart';
import 'package:geolocator/geolocator.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CollectionReference _notesCollection = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.currentUser!.uid)
      .collection('notes');

  /// 📍 Obtiene la ubicación actual
  Future<Map<String, double>> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        permission = await Geolocator.requestPermission();
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      return {'lat': position.latitude, 'lng': position.longitude};
    } catch (e) {
      print("❌ Error obteniendo ubicación: $e");
      return {};
    }
  }

  /// ➕ Crear nueva nota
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
              final location = await _getCurrentLocation();
              await _notesCollection.add({
                'title': titleController.text,
                'createdAt': DateTime.now(),
                'location': location,
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFffc40c)),
            child: const Text("Guardar", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  /// ✏️ Editar nota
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
              await _notesCollection.doc(note.id).update({
                'title': titleController.text,
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFffc40c)),
            child: const Text("Actualizar", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  /// 🗑 Eliminar nota
  Future<void> _deleteNote(Note note) async {
    await _notesCollection.doc(note.id).delete();
  }

  /// 📍 Mostrar ubicación si existe
  Widget _buildLocationInfo(Note note) {
    if (note.location != null &&
        note.location!['lat'] != null &&
        note.location!['lng'] != null) {
      return Text(
        'Ubicación: ${note.location!['lat']}, ${note.location!['lng']}',
        style: TextStyle(color: Colors.grey.shade400),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: user?.photoURL != null
                  ? NetworkImage(user!.photoURL!)
                  : null,
              child: user?.photoURL == null ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 12),
            Text(
              "Hola, ${user?.displayName ?? 'Usuario'}",
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await AuthService.signOut();
              if (mounted) Navigator.pushReplacementNamed(context, '/');
            },
            icon: const Icon(Icons.logout, color: Colors.red),
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _notesCollection.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note_add, size: 64, color: Colors.grey.shade600),
                  const SizedBox(height: 16),
                  Text(
                    'No tienes notas aún',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toca el botón + para agregar tu primera nota',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ],
              ),
            );
          }

          final notes = snapshot.data!.docs
              .map((doc) => Note.fromMap(doc.id, doc.data() as Map<String, dynamic>))
              .toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFffc40c).withOpacity(0.2),
                  ),
                ),
                child: ListTile(
                  title: Text(note.title, style: const TextStyle(color: Colors.white)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Creado: ${note.createdAt.day}/${note.createdAt.month}/${note.createdAt.year}',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                      _buildLocationInfo(note),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _editNote(note),
                        icon: const Icon(Icons.edit, color: Color(0xFFffc40c)),
                      ),
                      IconButton(
                        onPressed: () => _deleteNote(note),
                        icon: const Icon(Icons.delete, color: Colors.red),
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

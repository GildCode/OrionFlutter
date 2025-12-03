// lib/rating_dialog.dart
import 'package:flutter/material.dart';

class RatingDialog extends StatefulWidget {
  final String noteId;
  final String noteTitle;
  final List<String>? tags;
  final List<String> categories;
  final Function(int usefulness, int accuracy) onRate;

  const RatingDialog({
    super.key,
    required this.noteId,
    required this.noteTitle,
    required this.tags,
    required this.categories,
    required this.onRate,
  });

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int _usefulness = 0;
  int _accuracy = 0;

  Widget _buildRatingSection(String title, int currentValue, Function(int) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(5, (index) {
            final rating = index + 1;
            return GestureDetector(
              onTap: () => onChanged(rating),
              child: Icon(
                Icons.star,
                size: 32,
                color: rating <= currentValue ? const Color(0xFFffc40c) : Colors.grey.shade600,
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey.shade900,
      title: const Text('Finalizar y Calificar Nota', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('"${widget.noteTitle}"',
              style: TextStyle(color: Colors.grey.shade300, fontStyle: FontStyle.italic)),
          const SizedBox(height: 20),
          _buildRatingSection(
            '¿Qué tan útil fue la notificación?',
            _usefulness,
            (value) => setState(() => _usefulness = value),
          ),
          _buildRatingSection(
            '¿Qué tan precisa fue la ubicación?',
            _accuracy,
            (value) => setState(() => _accuracy = value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar', style: TextStyle(color: Colors.red)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFffc40c)),
          onPressed: _usefulness > 0 && _accuracy > 0
              ? () {
                  widget.onRate(_usefulness, _accuracy);
                  Navigator.pop(context);
                }
              : null,
          child: const Text('Finalizar y Calificar', style: TextStyle(color: Colors.black)),
        ),
      ],
    );
  }
}

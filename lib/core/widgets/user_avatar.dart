import 'package:flutter/material.dart';

/// Rundes Profilbild. Ohne Bild: Farbverlauf mit Anfangsbuchstabe
/// (oder Personen-Symbol, wenn kein Name bekannt ist).
class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double size;

  const UserAvatar({super.key, this.imageUrl, this.name, this.size = 40});

  Widget _fallback() {
    final n = name?.trim() ?? '';
    return n.isEmpty
        ? Icon(Icons.person, color: Colors.white, size: size * 0.5)
        : Text(
            n[0].toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: size * 0.4,
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [Colors.cyanAccent, Color(0xFF8E2DE2)]),
      ),
      child: imageUrl == null
          ? _fallback()
          : Image.network(
              imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(),
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : _fallback(),
            ),
    );
  }
}

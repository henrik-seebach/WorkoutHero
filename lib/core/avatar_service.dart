import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Profilbilder im privaten Storage-Bucket "avatars".
/// Pfad: <user-id>/avatar_<zeit>.<endung>. Sichtbar nur für einen selbst,
/// Freunde und offene Anfragen (Storage-Policy "avatars_select").
class AvatarService {
  static const _bucket = 'avatars';
  static SupabaseClient get _c => Supabase.instance.client;
  static String? get _me => _c.auth.currentUser?.id;

  static Future<String?> myPath() async {
    final me = _me;
    if (me == null) return null;
    final r = await _c
        .from('profiles')
        .select('avatar_path')
        .eq('id', me)
        .maybeSingle();
    return r?['avatar_path'] as String?;
  }

  static Future<String?> myUrl() async => signedUrl(await myPath());

  static Future<String?> signedUrl(String? path) async {
    if (path == null) return null;
    try {
      return await _c.storage.from(_bucket).createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  /// Mehrere Pfade auf einmal signieren (Freundesliste).
  static Future<Map<String, String>> signedUrls(List<String> paths) async {
    if (paths.isEmpty) return {};
    try {
      final res = await _c.storage.from(_bucket).createSignedUrls(paths, 3600);
      return {
        for (final s in res)
          if (s.signedUrl.isNotEmpty) s.path: s.signedUrl,
      };
    } catch (_) {
      return {};
    }
  }

  /// Bild aus der Galerie wählen und hochladen.
  /// Gibt false zurück, wenn der Nutzer abgebrochen hat.
  /// Wirft [NoProfileException], wenn noch kein Benutzername existiert.
  static Future<bool> pickAndUpload() async {
    final me = _me;
    if (me == null) return false;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (file == null) return false;

    final name = file.name.toLowerCase();
    final (ext, mime) = name.endsWith('.png')
        ? ('png', 'image/png')
        : name.endsWith('.webp')
            ? ('webp', 'image/webp')
            : ('jpg', 'image/jpeg');
    final path = '$me/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final old = await myPath();

    await _c.storage.from(_bucket).uploadBinary(
          path,
          await file.readAsBytes(),
          fileOptions: FileOptions(contentType: mime, upsert: true),
        );
    final updated = await _c
        .from('profiles')
        .update({'avatar_path': path})
        .eq('id', me)
        .select('id');
    if ((updated as List).isEmpty) {
      await _removeFiles([path]);
      throw NoProfileException();
    }
    if (old != null && old != path) await _removeFiles([old]);
    return true;
  }

  static Future<void> remove() async {
    final me = _me;
    if (me == null) return;
    final old = await myPath();
    await _c.from('profiles').update({'avatar_path': null}).eq('id', me);
    if (old != null) await _removeFiles([old]);
  }

  /// Vor dem Löschen des Kontos: alle eigenen Bilder entfernen.
  static Future<void> deleteAllMine() async {
    final me = _me;
    if (me == null) return;
    try {
      final files = await _c.storage.from(_bucket).list(path: me);
      await _removeFiles(files.map((f) => '$me/${f.name}').toList());
    } catch (_) {}
  }

  static Future<void> _removeFiles(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _c.storage.from(_bucket).remove(paths);
    } catch (_) {}
  }
}

class NoProfileException implements Exception {}

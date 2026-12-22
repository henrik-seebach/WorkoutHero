import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase_kv.dart';
import '../../../core/avatar_service.dart';

class PublicProfile {
  final String id;
  final String username;
  final int level;
  final int streak;
  final int totalWorkouts;
  final int totalReps;
  final List<({String id, String tier})> topBadges;
  final String? avatarPath;
  /// Signierte URL, wird nach dem Laden gesetzt.
  String? avatarUrl;

  PublicProfile({
    required this.id,
    required this.username,
    required this.level,
    this.streak = 0,
    this.totalWorkouts = 0,
    this.totalReps = 0,
    this.topBadges = const [],
    this.avatarPath,
    this.avatarUrl,
  });

  factory PublicProfile.fromRow(Map<String, dynamic> r) => PublicProfile(
        id: r['id'] as String,
        username: r['username'] as String,
        level: (r['level'] as num?)?.toInt() ?? 1,
        streak: (r['streak'] as num?)?.toInt() ?? 0,
        totalWorkouts: (r['total_workouts'] as num?)?.toInt() ?? 0,
        totalReps: (r['total_reps'] as num?)?.toInt() ?? 0,
        topBadges: ((r['top_badges'] as List?) ?? [])
            .map((b) => (
                  id: (b as Map)['id'] as String,
                  tier: b['tier'] as String,
                ))
            .toList(),
        avatarPath: r['avatar_path'] as String?,
      );
}

class FriendRequest {
  final String friendshipId;
  final PublicProfile profile;
  FriendRequest(this.friendshipId, this.profile);
}

enum UsernameResult { ok, invalid, taken, error }

class FriendsService {
  static SupabaseClient get _c => Supabase.instance.client;
  static String get _me => _c.auth.currentUser!.id;

  static final usernamePattern = RegExp(r'^[a-z0-9_]{3,20}$');

  static Future<String?> getMyUsername() async {
    final r = await _c
        .from('profiles')
        .select('username')
        .eq('id', _me)
        .maybeSingle();
    return r?['username'] as String?;
  }

  static Future<UsernameResult> setUsername(String raw) async {
    final name = raw.trim().toLowerCase();
    if (!usernamePattern.hasMatch(name)) return UsernameResult.invalid;
    try {
      await _c.from('profiles').upsert({'id': _me, 'username': name});
      return UsernameResult.ok;
    } on PostgrestException catch (e) {
      if (e.code == '23505') return UsernameResult.taken;
      return UsernameResult.error;
    }
  }

  /// Aktualisiert die Werte, die Freunde sehen. Ohne Benutzernamen passiert nichts.
  static Future<void> syncStats({
    required int level,
    required int streak,
    required int totalWorkouts,
    required int totalReps,
    required List<({String id, String tier})> topBadges,
  }) async {
    try {
      await _c.from('profiles').update({
        'level': level,
        'streak': streak,
        'total_workouts': totalWorkouts,
        'total_reps': totalReps,
        'top_badges': topBadges.map((b) => {'id': b.id, 'tier': b.tier}).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', _me);
    } catch (_) {
      // nicht kritisch
    }
  }

  static Future<List<PublicProfile>> search(String q) async {
    if (q.trim().length < 2) return [];
    final res = await _c.rpc('search_profiles', params: {'q': q});
    return (res as List)
        .map((r) => PublicProfile.fromRow(Map<String, dynamic>.from(r)))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> _myFriendships() async {
    final res = await _c
        .from('friendships')
        .select()
        .or('requester.eq.$_me,addressee.eq.$_me');
    return List<Map<String, dynamic>>.from(res as List);
  }

  static Future<Map<String, PublicProfile>> _profilesFor(List<String> ids) async {
    if (ids.isEmpty) return {};
    final res = await _c.from('profiles').select().inFilter('id', ids);
    final map = {
      for (final r in res as List)
        (r['id'] as String): PublicProfile.fromRow(Map<String, dynamic>.from(r))
    };
    final urls = await AvatarService.signedUrls(
        map.values.map((p) => p.avatarPath).whereType<String>().toList());
    for (final p in map.values) {
      p.avatarUrl = urls[p.avatarPath];
    }
    return map;
  }

  /// Lädt Freunde, eingehende und ausgehende Anfragen auf einmal.
  static Future<
      ({
        List<FriendRequest> friends,
        List<FriendRequest> incoming,
        Set<String> outgoingIds,
      })> loadAll() async {
    final rows = await _myFriendships();
    String other(Map r) =>
        r['requester'] == _me ? r['addressee'] as String : r['requester'] as String;
    final profiles = await _profilesFor(rows.map(other).toSet().toList());

    final friends = <FriendRequest>[];
    final incoming = <FriendRequest>[];
    final outgoing = <String>{};
    for (final r in rows) {
      final p = profiles[other(r)];
      if (r['status'] == 'accepted') {
        if (p != null) friends.add(FriendRequest(r['id'] as String, p));
      } else if (r['addressee'] == _me) {
        if (p != null) incoming.add(FriendRequest(r['id'] as String, p));
      } else {
        outgoing.add(other(r));
      }
    }
    friends.sort((a, b) => b.profile.level.compareTo(a.profile.level));
    return (friends: friends, incoming: incoming, outgoingIds: outgoing);
  }

  static Future<void> sendRequest(String userId) =>
      _c.from('friendships').insert({'requester': _me, 'addressee': userId});

  static Future<void> accept(String friendshipId) => _c
      .from('friendships')
      .update({'status': 'accepted'}).eq('id', friendshipId);

  static Future<void> remove(String friendshipId) =>
      _c.from('friendships').delete().eq('id', friendshipId);

  /// Blockieren: entfernt auch Freundschaft/Anfragen in beide Richtungen.
  static Future<void> block(String userId) =>
      _c.rpc('block_user', params: {'target': userId});

  static Future<void> unblock(String userId) =>
      _c.from('blocks').delete().eq('blocker', _me).eq('blocked', userId);

  static Future<List<({String id, String? username})>> blockedUsers() async {
    final res = await _c.rpc('my_blocked_users');
    return [
      for (final r in res as List)
        (id: r['id'] as String, username: r['username'] as String?)
    ];
  }

  static const _seenKey = 'friends_seen_at';

  /// Rote Zahl am Freunde-Button: offene Anfragen an mich + neu angenommene
  /// eigene Anfragen, seit die Freunde-Seite zuletzt geöffnet wurde.
  static Future<int> notificationCount() async {
    try {
      final rows = await _myFriendships();
      final seenRaw = await SupabaseKV.getString(_seenKey);
      final seen = seenRaw != null ? DateTime.tryParse(seenRaw) : null;
      var count = 0;
      for (final r in rows) {
        if (r['status'] == 'pending' && r['addressee'] == _me) {
          count++;
        } else if (r['status'] == 'accepted' && r['requester'] == _me) {
          final at = r['accepted_at'] != null
              ? DateTime.tryParse(r['accepted_at'] as String)
              : null;
          if (at != null && (seen == null || at.isAfter(seen))) count++;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> markSeen() =>
      SupabaseKV.setString(_seenKey, DateTime.now().toUtc().toIso8601String());
}

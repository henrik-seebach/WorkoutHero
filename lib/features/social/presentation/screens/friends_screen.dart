import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/safety_actions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/friends_service.dart';
import 'friend_profile_screen.dart';
import '../../../../core/l10n.dart';

Color get _bg => AppColors.bg;
Color get _card => AppColors.surface;
const _purple = Color(0xFF8E2DE2);

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  String? _username;
  bool _loading = true;
  List<FriendRequest> _friends = [];
  List<FriendRequest> _incoming = [];
  Set<String> _outgoing = {};

  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<PublicProfile> _results = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _load();
    FriendsService.markSeen();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final name = await FriendsService.getMyUsername();
      if (name != null) {
        final all = await FriendsService.loadAll();
        _friends = all.friends;
        _incoming = all.incoming;
        _outgoing = all.outgoingIds;
      }
      _username = name;
    } catch (e) {
      debugPrint('Freunde laden fehlgeschlagen: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _onSearchChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (q.trim().length < 2) {
        if (mounted) setState(() => _results = []);
        return;
      }
      setState(() => _searching = true);
      try {
        final r = await FriendsService.search(q);
        if (mounted) setState(() => _results = r);
      } finally {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  void _snack(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _sendRequest(PublicProfile p) async {
    try {
      await FriendsService.sendRequest(p.id);
      setState(() => _outgoing.add(p.id));
      _snack(t('Anfrage an ${p.username} gesendet', 'Request sent to ${p.username}'));
    } catch (e) {
      _snack(t('Anfrage nicht möglich (evtl. schon angefragt)', 'Request not possible (maybe already sent)'));
    }
  }

  Future<void> _accept(FriendRequest r) async {
    await FriendsService.accept(r.friendshipId);
    _load();
  }

  Future<void> _decline(FriendRequest r) async {
    await FriendsService.remove(r.friendshipId);
    _load();
  }

  Future<void> _openProfile(PublicProfile p) async {
    final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => FriendProfileScreen(profile: p)));
    if (changed == true) _load();
  }

  Future<void> _safety(PublicProfile p, {FriendRequest? friend}) async {
    final changed = await SafetyActions.showSheet(context, p,
        onRemoveFriend: friend == null ? null : () => _removeFriend(friend));
    if (changed) {
      setState(() => _results.removeWhere((r) => r.id == p.id));
      _load();
    }
  }

  Future<void> _removeFriend(FriendRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        title: Text(t('${r.profile.username} entfernen?', 'Remove ${r.profile.username}?'),
            style: TextStyle(color: AppColors.text)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Entfernen', 'Remove'),
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok == true) {
      await FriendsService.remove(r.friendshipId);
      _load();
    }
  }

  Future<void> _pickUsername() async {
    final ctrl = TextEditingController(text: _username ?? '');
    String? error;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: _card,
          title: Text(t('Benutzername', 'Username'), style: TextStyle(color: AppColors.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('Damit dich Freunde finden können. 3–20 Zeichen, nur Kleinbuchstaben, Zahlen und _.', 'So friends can find you. 3–20 characters, only lowercase letters, numbers and _.'),
                style: TextStyle(color: AppColors.t54, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  prefixText: '@',
                  prefixStyle: TextStyle(color: AppColors.t54),
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t('Abbrechen', 'Cancel'))),
            TextButton(
              onPressed: () async {
                final res = await FriendsService.setUsername(ctrl.text);
                switch (res) {
                  case UsernameResult.ok:
                    if (ctx.mounted) Navigator.pop(ctx, ctrl.text.trim().toLowerCase());
                  case UsernameResult.invalid:
                    setD(() => error = t('Nur a–z, 0–9 und _, 3–20 Zeichen', 'Only a–z, 0–9 and _, 3–20 characters'));
                  case UsernameResult.taken:
                    setD(() => error = t('Schon vergeben', 'Already taken'));
                  case UsernameResult.error:
                    setD(() => error = t('Fehler, bitte nochmal versuchen', 'Error, please try again'));
                }
              },
              child: Text(t('Speichern', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (name != null) {
      setState(() => _loading = true);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Freunde', 'Friends')),
        actions: [
          if (_username != null)
            TextButton(
              onPressed: _pickUsername,
              child: Text('@$_username',
                  style: TextStyle(color: AppColors.t54)),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _username == null
                ? _buildNoUsername()
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _buildContent(),
                  ),
      ),
    );
  }

  Widget _buildNoUsername() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.group_outlined, color: AppColors.t38, size: 64),
          const SizedBox(height: 16),
          Text(t('Leg einen Benutzernamen fest', 'Choose a username'),
              style: TextStyle(
                  color: AppColors.text, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            t('Darüber können dich Freunde finden und dein Level, deinen Streak und deine besten Badges sehen.', 'Friends can find you by it and see your level, your streak and your top badges.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.t54, fontSize: 13),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _pickUsername,
              style: ElevatedButton.styleFrom(
                backgroundColor: _purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(t('Benutzernamen wählen', 'Choose username'),
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Text(t,
            style: TextStyle(
                color: AppColors.t38,
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.bold)),
      );

  Widget _buildContent() {
    final friendIds = _friends.map((f) => f.profile.id).toSet();
    final incomingIds = _incoming.map((f) => f.profile.id).toSet();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        TextField(
          controller: _searchCtrl,
          onChanged: _onSearchChanged,
          style: TextStyle(color: AppColors.text),
          decoration: InputDecoration(
            hintText: t('Benutzername suchen …', 'Search username …'),
            hintStyle: TextStyle(color: AppColors.t38),
            prefixIcon: Icon(Icons.search, color: AppColors.t38),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : null,
            filled: true,
            fillColor: _card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        if (_results.isNotEmpty) ...[
          _section(t('SUCHERGEBNISSE', 'SEARCH RESULTS')),
          for (final p in _results)
            _PersonTile(
              profile: p,
              onLongPress: () => _safety(p),
              trailing: friendIds.contains(p.id)
                  ? _StatusText(t('Befreundet', 'Friends'))
                  : _outgoing.contains(p.id)
                      ? _StatusText(t('Angefragt', 'Requested'))
                      : incomingIds.contains(p.id)
                          ? _StatusText(t('Hat dich angefragt', 'Requested you'))
                          : IconButton(
                              icon: Icon(Icons.person_add_alt_1,
                                  color: AppColors.cyan),
                              onPressed: () => _sendRequest(p),
                            ),
            ),
        ] else if (_searchCtrl.text.trim().length >= 2 && !_searching) ...[
          Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(t('Niemand gefunden.', 'No one found.'),
                style: TextStyle(color: AppColors.t38)),
          ),
        ],
        if (_incoming.isNotEmpty) ...[
          _section(t('ANFRAGEN', 'REQUESTS')),
          for (final r in _incoming)
            _PersonTile(
              profile: r.profile,
              onTap: () => _openProfile(r.profile),
              onLongPress: () => _safety(r.profile),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.close, color: AppColors.t38),
                    onPressed: () => _decline(r),
                  ),
                  IconButton(
                    icon: Icon(Icons.check_circle, color: AppColors.green),
                    onPressed: () => _accept(r),
                  ),
                ],
              ),
            ),
        ],
        _section(t('FREUNDE (${_friends.length})', 'FRIENDS (${_friends.length})')),
        if (_friends.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.t12),
            ),
            child: Text(
              t('Noch keine Freunde. Such oben nach einem Benutzernamen und schick eine Anfrage.', 'No friends yet. Search for a username above and send a request.'),
              style: TextStyle(color: AppColors.t54, fontSize: 13),
            ),
          )
        else
          for (final f in _friends)
            _PersonTile(
              profile: f.profile,
              showStreak: true,
              onTap: () => _openProfile(f.profile),
              onLongPress: () => _safety(f.profile, friend: f),
              trailing: Icon(Icons.chevron_right, color: AppColors.t24),
            ),
        if (_friends.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(t('Lange drücken für Entfernen, Melden oder Blockieren', 'Long-press to remove, report or block'),
                style: TextStyle(color: AppColors.t24, fontSize: 11)),
          ),
      ],
    );
  }
}

class _StatusText extends StatelessWidget {
  final String text;
  const _StatusText(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Text(text,
            style: TextStyle(color: AppColors.t38, fontSize: 12)),
      );
}

class _PersonTile extends StatelessWidget {
  final PublicProfile profile;
  final Widget trailing;
  final bool showStreak;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _PersonTile({
    required this.profile,
    required this.trailing,
    this.showStreak = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            child: Row(
              children: [
                UserAvatar(
                    imageUrl: profile.avatarUrl, name: profile.username, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('@${profile.username}',
                          style: TextStyle(
                              color: AppColors.text, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        showStreak
                            ? 'Level ${profile.level} · 🔥 ${profile.streak}'
                            : 'Level ${profile.level}',
                        style: TextStyle(color: AppColors.t54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

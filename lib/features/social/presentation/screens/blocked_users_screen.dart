import 'package:flutter/material.dart';

import '../../../../core/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/friends_service.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  List<({String id, String? username})>? _users;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await FriendsService.blockedUsers();
      if (mounted) setState(() => _users = list);
    } catch (_) {
      if (mounted) setState(() => _users = []);
    }
  }

  Future<void> _unblock(({String id, String? username}) u) async {
    await FriendsService.unblock(u.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final users = _users;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Blockierte Nutzer', 'Blocked users')),
      ),
      body: users == null
          ? const Center(child: CircularProgressIndicator())
          : users.isEmpty
              ? Center(
                  child: Text(t('Du hast niemanden blockiert.', 'You haven\'t blocked anyone.'),
                      style: TextStyle(color: AppColors.t54)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final u = users[i];
                    return Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.t12),
                      ),
                      child: ListTile(
                        leading: Icon(Icons.block, color: AppColors.t38),
                        title: Text(
                            u.username != null ? '@${u.username}' : t('Unbekannt', 'Unknown'),
                            style: TextStyle(color: AppColors.text)),
                        trailing: TextButton(
                          onPressed: () => _unblock(u),
                          child: Text(t('Aufheben', 'Unblock')),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

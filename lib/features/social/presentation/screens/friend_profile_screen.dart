import 'package:flutter/material.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../gym_mode/domain/badge_service.dart';
import '../../domain/friends_service.dart';
import '../../../../core/l10n.dart';

class FriendProfileScreen extends StatelessWidget {
  final PublicProfile profile;
  const FriendProfileScreen({super.key, required this.profile});

  static Color tierColor(String tier) => switch (tier) {
        'Bronze' => const Color(0xFFCD7F32),
        'Silber' => const Color(0xFFC0C0C0),
        'Gold' => const Color(0xFFFFD700),
        'Platin' => Colors.cyanAccent,
        'Freigeschaltet' => Colors.amber,
        _ => Colors.white24,
      };

  @override
  Widget build(BuildContext context) {
    final defs = {for (final d in badgeDefs) d.id: d};

    Widget stat(String label, String value, IconData icon, Color color) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF17171F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 6),
                Text(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 9.5, letterSpacing: 1)),
              ],
            ),
          ),
        );

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: UserAvatar(
                  imageUrl: profile.avatarUrl, name: profile.username, size: 88),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text('@${profile.username}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                  'Level ${profile.level}',
                  style: const TextStyle(color: Colors.cyanAccent, fontSize: 14)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                stat('STREAK', '${profile.streak}', Icons.local_fire_department,
                    Colors.orange),
                const SizedBox(width: 10),
                stat(t('TRAININGS', 'WORKOUTS'), '${profile.totalWorkouts}',
                    Icons.event_available, const Color(0xFFB57BFF)),
                const SizedBox(width: 10),
                stat('REPS', '${profile.totalReps}', Icons.fitness_center,
                    Colors.cyanAccent),
              ],
            ),
            const SizedBox(height: 28),
            Text(t('BESTE BADGES', 'TOP BADGES'),
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (profile.topBadges.isEmpty)
              Text(t('Noch keine Badges freigeschaltet.', 'No badges unlocked yet.'),
                  style: TextStyle(color: Colors.white38))
            else
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 14,
                childAspectRatio: 0.7,
                children: [
                  for (final b in profile.topBadges)
                    if (defs[b.id] != null)
                      SizedBox(
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF17171F),
                                border: Border.all(
                                    color: tierColor(b.tier).withValues(alpha: 0.7),
                                    width: 2),
                              ),
                              child: Icon(defs[b.id]!.icon,
                                  color: tierColor(b.tier), size: 24),
                            ),
                            const SizedBox(height: 6),
                            Text(defs[b.id]!.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 9.5)),
                            Text(tierLabel(b.tier),
                                style: TextStyle(
                                    color: tierColor(b.tier),
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../gym_mode/domain/badge_service.dart';
import '../../domain/friends_service.dart';
import '../../../../core/l10n.dart';
import '../widgets/safety_actions.dart';

class FriendProfileScreen extends StatelessWidget {
  final PublicProfile profile;
  const FriendProfileScreen({super.key, required this.profile});

  static Color tierColor(String tier) => switch (tier) {
        'Bronze' => const Color(0xFFCD7F32),
        'Silber' => const Color(0xFFC0C0C0),
        'Gold' => const Color(0xFFFFD700),
        'Platin' => AppColors.cyan,
        'Freigeschaltet' => Colors.amber,
        _ => AppColors.t24,
      };

  @override
  Widget build(BuildContext context) {
    final defs = {for (final d in badgeDefs) d.id: d};

    Widget stat(String label, String value, IconData icon, Color color) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.t12),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 6),
                Text(value,
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(
                        color: AppColors.t38, fontSize: 9.5, letterSpacing: 1)),
              ],
            ),
          ),
        );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: t('Melden oder blockieren', 'Report or block'),
            icon: const Icon(Icons.more_vert),
            onPressed: () async {
              final blocked = await SafetyActions.showSheet(context, profile);
              if (blocked && context.mounted) Navigator.pop(context, true);
            },
          ),
        ],
      ),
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
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                  'Level ${profile.level}',
                  style: TextStyle(color: AppColors.cyan, fontSize: 14)),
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
                    AppColors.cyan),
              ],
            ),
            const SizedBox(height: 28),
            Text(t('BESTE BADGES', 'TOP BADGES'),
                style: TextStyle(
                    color: AppColors.t38,
                    fontSize: 11,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (profile.topBadges.isEmpty)
              Text(t('Noch keine Badges freigeschaltet.', 'No badges unlocked yet.'),
                  style: TextStyle(color: AppColors.t38))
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
                                color: AppColors.surface,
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
                                style: TextStyle(
                                    color: AppColors.t70, fontSize: 9.5)),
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

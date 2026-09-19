import 'package:flutter/material.dart';
import '../models/school_models.dart';

/// Shown after finishing a lesson.
/// Mirrors the React Lesson.jsx reward screen.
/// Receives the raw result from /school/lessons/:id/finish:
/// {
///   "ok": true,
///   "xp_earned": N,
///   "gems_earned": N,
///   "adventure": {
///     "just_unlocked": bool,
///     "location_reward": { "xp": N, "gems": N },
///     "steps_within_segment": N,
///     "quests_claimed": [ { "title_en": ..., "title_ar": ..., "reward_xp": N, "reward_gems": N, "reward_item_id": ... } ]
///   }
/// }
class LessonRewardScreen extends StatelessWidget {
  const LessonRewardScreen({
    super.key,
    required this.result,
    required this.lessonTitle,
    this.onSeeMap,
    this.onBackToSubjects,
  });

  final Map<String, dynamic> result;
  final String lessonTitle;
  final VoidCallback? onSeeMap;
  final VoidCallback? onBackToSubjects;

  @override
  Widget build(BuildContext context) {
    final xpEarned = (result['xp_earned'] as num?)?.toInt() ?? 0;
    final gemsEarned = (result['gems_earned'] as num?)?.toInt() ?? 0;
    final adv = (result['adventure'] as Map?)?.cast<String, dynamic>() ?? {};
    final justUnlocked = adv['just_unlocked'] == true;
    final locationReward = (adv['location_reward'] as Map?)?.cast<String, dynamic>() ?? {};
    final locXp = (locationReward['xp'] as num?)?.toInt() ?? 0;
    final locGems = (locationReward['gems'] as num?)?.toInt() ?? 0;
    final steps = (adv['steps_within_segment'] as num?)?.toInt() ?? 0;
    final quests = ((adv['quests_claimed'] as List?) ?? []).cast<Map>();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 20),
            const Center(child: Text('🎉', style: TextStyle(fontSize: 80))),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Lesson complete!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                lessonTitle,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // XP + Gems cards
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF10B981), width: 2),
                    ),
                    child: Column(
                      children: [
                        const Text('XP EARNED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF047857),
                              letterSpacing: 1,
                            )),
                        const SizedBox(height: 8),
                        Text('+$xpEarned',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF065F46),
                            )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF3B82F6), width: 2),
                    ),
                    child: Column(
                      children: [
                        const Text('GEMS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1D4ED8),
                              letterSpacing: 1,
                            )),
                        const SizedBox(height: 8),
                        Text('+$gemsEarned',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E3A8A),
                            )),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Quest complete banners
            if (quests.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF8B5CF6), width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('📜', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 8),
                      Text(
                        '${quests.length} quest${quests.length == 1 ? '' : 's'} complete!',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFF5B21B6),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    ...quests.map((q) {
                      final xp = (q['reward_xp'] as num?)?.toInt() ?? 0;
                      final gems = (q['reward_gems'] as num?)?.toInt() ?? 0;
                      final hasItem = q['reward_item_id'] != null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                (q['title_en'] ?? '').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5B21B6),
                                ),
                              ),
                            ),
                            Text(
                              '+$xp XP · +$gems 💎${hasItem ? ' · 🏆' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF7C3AED),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],

            // New location unlocked
            if (justUnlocked) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF59E0B), width: 2),
                ),
                child: Column(
                  children: [
                    const Text('🗺', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 8),
                    const Text(
                      'New location unlocked!',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: Color(0xFF78350F),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '+$locXp XP bonus · +$locGems 💎',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF92400E),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Progress
            const SizedBox(height: 20),
            Center(
              child: Text(
                'Progress: $steps/3 steps to next location',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),

            const SizedBox(height: 32),

            // Actions
            if (onSeeMap != null)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: onSeeMap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    '🧭 See it on the map',
                    style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (onBackToSubjects != null)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: onBackToSubjects,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFE4E4E7), width: 2),
                    ),
                  ),
                  child: const Text(
                    'Back to subjects',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

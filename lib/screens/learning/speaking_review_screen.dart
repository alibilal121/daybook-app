import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../providers/speaking_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/db/db.dart';

/// Lists the user's past speaking submissions — mirrors
/// React pages/practice/SpeakingReview.jsx
class SpeakingReviewScreen extends StatefulWidget {
  const SpeakingReviewScreen({super.key});

  @override
  State<SpeakingReviewScreen> createState() => _SpeakingReviewScreenState();
}

class _SpeakingReviewScreenState extends State<SpeakingReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SpeakingProvider>().loadAllMySubmissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Speaking review')),
      body: Consumer<SpeakingProvider>(
        builder: (context, sp, _) {
          final subs = sp.submissions;
          if (subs.isEmpty) {
            return const DbEmptyState(
              icon: LucideIcons.mic,
              title: 'No submissions yet',
              body: 'Record a speaking prompt and it will show up here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => sp.loadAllMySubmissions(),
            child: ListView.separated(
              padding: const EdgeInsets.all(DbSpace.x4),
              itemCount: subs.length,
              separatorBuilder: (_, __) => const SizedBox(height: DbSpace.x3),
              itemBuilder: (context, i) {
                final s = subs[i];
                return DbCard(
                  padding: const EdgeInsets.all(DbSpace.x4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: c.primary.withValues(alpha: 0.10),
                              borderRadius: DbRadius.rMd,
                            ),
                            child:
                                Icon(LucideIcons.mic, size: 20, color: c.primary),
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '#${s.id} · ${_fmtDuration(s.durationMs)}',
                                  style: DbType.title.copyWith(color: c.text),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _fmtDate(s.submittedAt),
                                  style: DbType.caption.copyWith(color: c.textMuted),
                                ),
                              ],
                            ),
                          ),
                          DbPill(
                            label: s.status,
                            color: _statusColor(s.status, c),
                          ),
                        ],
                      ),
                      if (s.score != null) ...[
                        const SizedBox(height: DbSpace.x3),
                        Row(
                          children: [
                            Icon(LucideIcons.star, size: 14, color: c.warning),
                            const SizedBox(width: 4),
                            Text(
                              'Score: ${s.score}',
                              style: DbType.caption.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (s.feedback != null && s.feedback!.isNotEmpty) ...[
                        const SizedBox(height: DbSpace.x2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(LucideIcons.sparkles, size: 14, color: c.warning),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.feedback!,
                                style: DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

Color _statusColor(String status, DbColors c) {
  switch (status.toLowerCase()) {
    case 'scored':
    case 'completed':
    case 'done':
      return c.success;
    case 'pending':
    case 'processing':
      return c.warning;
    case 'failed':
    case 'error':
      return c.danger;
    default:
      return c.textMuted;
  }
}

String _fmtDuration(int ms) {
  final s = (ms / 1000).round();
  return '${s}s';
}

String _fmtDate(DateTime? d) {
  if (d == null) return '';
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

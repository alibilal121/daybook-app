import '../../providers/auto_steps_provider.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';

class BodyTab extends StatefulWidget {
  const BodyTab({super.key});
  @override
  State<BodyTab> createState() => _BodyTabState();
}

class _BodyTabState extends State<BodyTab> {
  static const _meds = [
    {'key': 'magnesium', 'label': 'Magnesium', 'time': 'AM'},
    {'key': 'vitaminD', 'label': 'Vitamin D', 'time': 'AM'},
    {'key': 'multivitamin', 'label': 'Multivitamin', 'time': 'Lunch'},
    {'key': 'melatonin', 'label': 'Melatonin', 'time': 'Night'},
  ];

  final Map<String, bool> _medsState = {
    'magnesium': false,
    'vitaminD': false,
    'multivitamin': false,
    'melatonin': false,
  };
  int _water = 0;
  int _steps = 0;

  /// Automatic count from the motion sensor; null when it is off or unavailable.
  int? get _autoSteps => context.watch<AutoStepsProvider>().steps;
  final _sleepCtrl = TextEditingController();
  int _sleepQuality = 0;

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _sleepCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/settings');
      final d = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};
      final rawMeds = d['meds'];
      if (rawMeds is Map) {
        for (final k in _medsState.keys) {
          _medsState[k] = rawMeds[k] == true;
        }
      }
      if (!mounted) return;
      setState(() {
        _water = (d['water'] as num?)?.toInt() ?? 0;
        _steps = (d['steps'] as num?)?.toInt() ?? 0;
        _sleepCtrl.text = (d['hoursSlept'] ?? '').toString();
        _sleepQuality = (d['sleepQuality'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final api = context.read<ApiClient>();
      await Future.wait([
        api.post('/settings', data: {'key': 'meds', 'value': _medsState}),
        api.post('/settings', data: {'key': 'water', 'value': _water}),
        api.post('/settings',
            data: {'key': 'steps', 'value': _autoSteps ?? _steps}),
        api.post('/settings',
            data: {'key': 'hoursSlept', 'value': _sleepCtrl.text}),
        api.post('/settings',
            data: {'key': 'sleepQuality', 'value': _sleepQuality}),
      ]);
      if (!mounted) return;
      _snack(context.t('auto.saved'));
    } catch (_) {
      if (!mounted) return;
      _snack(context.t('auto.failed_to_save'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (_loading) {
      return GridView.count(
        crossAxisCount: MediaQuery.of(context).size.width >= 720 ? 2 : 1,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.2,
        padding: const EdgeInsets.all(16),
        children: List.generate(
            4,
            (_) => Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.border),
                  ),
                )),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16 + kBottomNavReserve),
      children: [
        _BodyCard(
          icon: LucideIcons.pill,
          iconColor: c.primary,
          title: context.t('body.medications'),
          subtitle:
              context.t('body.takenOf', {'taken': (_medsState.values.where((v) => v).length).toString(), 'total': (_meds.length).toString()}),
          child: Column(
            children: [
              for (final m in _meds) ...[
                const SizedBox(height: 4),
                _MedRow(
                  label: m['label']!,
                  time: m['time']!,
                  on: _medsState[m['key']]!,
                  onTap: () => setState(
                      () => _medsState[m['key']!] = !_medsState[m['key']]!),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BodyCard(
          icon: LucideIcons.droplet,
          iconColor: const Color(0xFF0EA5E9),
          title: context.t('body.water'),
          subtitle: context.t('ui.5_glasses', {'v0': (_water).toString()}),
          child: Column(
            children: [
              Row(
                children: List.generate(5, (i) {
                  final on = i < _water;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 4 ? 6 : 0),
                      child: GestureDetector(
                        onTap: () => setState(
                            () => _water = i + 1 == _water ? i : i + 1),
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            color: on ? const Color(0xFFE0F2FE) : c.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: on ? const Color(0xFF7DD3FC) : c.border,
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            LucideIcons.droplet,
                            size: 22,
                            color: on
                                ? const Color(0xFF0EA5E9)
                                : const Color(0xFFD4D4D8),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_water / 5).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: const Color(0xFFF4F4F5),
                  color: const Color(0xFF0EA5E9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BodyCard(
          icon: LucideIcons.footprints,
          iconColor: const Color(0xFF7C3AED),
          title: context.t('body.movement'),
          subtitle: context.t('ui.8_000_steps', {'v0': (_thousands(_autoSteps ?? _steps)).toString()}),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SizedBox(
                    width: 130,
                    child: TextField(
                      keyboardType: TextInputType.number,
                      readOnly: _autoSteps != null,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) =>
                          setState(() => _steps = int.tryParse(v) ?? 0),
                      controller: TextEditingController(
                          text: (_autoSteps ?? _steps) == 0
                              ? ''
                              : '${_autoSteps ?? _steps}'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                        color: c.text,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        filled: true,
                        fillColor: c.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: c.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: c.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(context.t('body.steps'),
                      style: TextStyle(fontSize: 13, color: c.textMuted)),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ((_autoSteps ?? _steps) / 8000).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: const Color(0xFFF4F4F5),
                  color: const Color(0xFF7C3AED),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BodyCard(
          icon: LucideIcons.moonStar,
          iconColor: const Color(0xFF4F46E5),
          title: context.t('body.sleep'),
          subtitle: context.t('body.lastNight'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _sleepCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                        color: c.text,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        filled: true,
                        fillColor: c.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: c.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: c.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(context.t('body.hours'),
                      style: TextStyle(fontSize: 13, color: c.textMuted)),
                ],
              ),
              const SizedBox(height: 14),
              Text(context.t('body.quality'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: c.textMuted,
                  )),
              const SizedBox(height: 6),
              Row(
                children: List.generate(5, (i) {
                  final on = _sleepQuality >= i + 1;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 4 ? 6 : 0),
                      child: GestureDetector(
                        onTap: () => setState(() => _sleepQuality = i + 1),
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: on ? const Color(0xFFEEF2FF) : c.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: on ? const Color(0xFF4F46E5) : c.border,
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: on
                                  ? const Color(0xFF4338CA)
                                  : const Color(0xFFA1A1AA),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: c.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(_saving ? context.t('auto.saving') : context.t('body.saveLog')),
          ),
        ),
      ],
    );
  }
}

String _thousands(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

class _BodyCard extends StatelessWidget {
  const _BodyCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: DbRadius.rMd,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: DbType.title.copyWith(color: c.text),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x4),
          child,
        ],
      ),
    );
  }
}

class _MedRow extends StatelessWidget {
  const _MedRow({
    required this.label,
    required this.time,
    required this.on,
    required this.onTap,
  });
  final String label;
  final String time;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: DbRadius.rMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x3, vertical: DbSpace.x3,
          ),
          child: Row(
            children: [
              // Checkbox
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: on ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: on ? c.primary : c.borderStrong,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: on
                    ? const Icon(LucideIcons.check,
                        size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: on ? c.textMuted : c.text,
                    decoration: on ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              Text(
                time.toUpperCase(),
                style: DbType.label.copyWith(
                  color: c.textFaint,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

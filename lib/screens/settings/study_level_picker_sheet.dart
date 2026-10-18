import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../widgets/db/db.dart';

/// React StudyLevelSheet parity: one modal, grades first, optional branches
/// second. The parent owns enrollment; this sheet only selects IDs.
class StudyLevelPickerSheet extends StatefulWidget {
  const StudyLevelPickerSheet({
    super.key,
    required this.language,
    required this.grades,
    required this.branchesByGrade,
    this.currentGradeId,
    this.currentBranchId,
    required this.onSelected,
  });

  final String language;
  final List<Map<String, dynamic>> grades;
  final Map<String, List<Map<String, dynamic>>> branchesByGrade;
  final String? currentGradeId;
  final String? currentBranchId;
  final Future<bool> Function(String gradeId, String? branchId) onSelected;

  @override
  State<StudyLevelPickerSheet> createState() => _StudyLevelPickerSheetState();
}

class _StudyLevelPickerSheetState extends State<StudyLevelPickerSheet> {
  String? _pendingGrade;
  bool _saving = false;

  bool get ar => widget.language == 'ar';

  String _name(Map<String, dynamic> value) => ((ar
              ? value['name_ar'] ?? value['name_en']
              : value['name_en'] ?? value['name_ar']) ??
          value['id'])
      .toString();

  Future<void> _select(String gradeId, String? branchId) async {
    if (_saving) return;
    setState(() => _saving = true);
    var saved = false;
    try {
      saved = await widget.onSelected(gradeId, branchId);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (saved && mounted) Navigator.of(context).pop();
  }

  void _pickGrade(Map<String, dynamic> grade) {
    final id = grade['id'].toString();
    if (_saving) return;
    if ((widget.branchesByGrade[id] ?? []).isNotEmpty) {
      setState(() => _pendingGrade = id);
    } else {
      _select(id, null);
    }
  }

  Widget _item({
    required String id,
    required String title,
    required bool current,
    required bool hasBranches,
    required VoidCallback onTap,
  }) {
    final c = DbColors.of(context);
    return Material(
      color: current ? c.primary.withValues(alpha: 0.07) : c.surface,
      child: InkWell(
        onTap: _saving ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 11, 18, 11),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: current ? c.primary : c.text,
                          fontSize: 14,
                          fontWeight:
                              current ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      if (hasBranches) _tag(ar ? 'فرع' : 'Branch', c.primary),
                      if (current) _tag(ar ? 'الحالية' : 'Current', c.primary),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? LucideIcons.chevronLeft
                      : LucideIcons.chevronRight,
                  color: c.textMuted,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tag(String label, Color color) => Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isBranchStep = _pendingGrade != null;
    final branches =
        widget.branchesByGrade[_pendingGrade] ?? const <Map<String, dynamic>>[];
    return SafeArea(
      top: false,
      child: Material(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 12, 16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _saving
                          ? null
                          : isBranchStep
                              ? () => setState(() => _pendingGrade = null)
                              : null,
                      icon: Icon(
                        isBranchStep
                            ? (Directionality.of(context) == TextDirection.rtl
                                ? LucideIcons.chevronRight
                                : LucideIcons.chevronLeft)
                            : LucideIcons.graduationCap,
                        color: c.primary,
                        size: 21,
                      ),
                      tooltip: isBranchStep
                          ? (ar ? 'رجوع' : 'Back')
                          : (ar ? 'المرحلة الدراسية' : 'Study level'),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        isBranchStep
                            ? (ar ? 'اختر الفرع' : 'Choose your branch')
                            : (ar
                                ? 'اختر المرحلة الدراسية'
                                : 'Choose your study level'),
                        style: TextStyle(
                            color: c.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      icon: Icon(LucideIcons.x, color: c.textMuted, size: 20),
                      tooltip: ar ? 'إغلاق' : context.t('notif.close'),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (!isBranchStep && widget.grades.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(26),
                        child: Text(
                          ar ? 'لا توجد مراحل متاحة' : context.t('ui.no_levels_available'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.textMuted),
                        ),
                      ),
                    if (!isBranchStep)
                      for (final grade in widget.grades)
                        _item(
                          id: grade['id'].toString(),
                          title: _name(grade),
                          current:
                              grade['id'].toString() == widget.currentGradeId,
                          hasBranches:
                              (widget.branchesByGrade[grade['id'].toString()] ??
                                      [])
                                  .isNotEmpty,
                          onTap: () => _pickGrade(grade),
                        ),
                    if (isBranchStep)
                      for (final branch in branches)
                        _item(
                          id: branch['id'].toString(),
                          title: _name(branch),
                          current: branch['id'].toString() ==
                                  widget.currentBranchId &&
                              _pendingGrade == widget.currentGradeId,
                          hasBranches: false,
                          onTap: () =>
                              _select(_pendingGrade!, branch['id'].toString()),
                        ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(ar ? 'إلغاء' : context.t('adv.cancel'),
                      style: TextStyle(color: c.textMuted)),
                ),
              ),
              if (_saving)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

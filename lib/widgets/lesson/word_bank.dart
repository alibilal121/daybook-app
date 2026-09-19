import 'package:flutter/material.dart';

/// Tap-to-build word bank — matches React components/lesson/WordBank.jsx.
class WordBank extends StatelessWidget {
  const WordBank({
    super.key,
    required this.options,
    required this.answer, // indices into [options]
    required this.onChange,
    required this.status, // null | true | false
    required this.disabled,
  });

  final List<String> options;
  final List<int> answer;
  final ValueChanged<List<int>> onChange;
  final bool? status;
  final bool disabled;

  static const _ink = Color(0xFF18181B);
  static const _slate = Color(0xFF71717A);
  static const _line = Color(0xFFE4E4E7);
  static const _paper = Color(0xFFFAFAFA);
  static const _green = Color(0xFF10B981);
  static const _greenBg = Color(0xFFECFDF5);
  static const _rose = Color(0xFFF43F5E);
  static const _roseBg = Color(0xFFFEF2F2);
  static const _chipZinc = Color(0xFFF4F4F5);

  void _addChip(int idx) {
    if (disabled || answer.contains(idx)) return;
    onChange([...answer, idx]);
  }

  void _removeChip(int pos) {
    if (disabled) return;
    final next = [...answer]..removeAt(pos);
    onChange(next);
  }

  @override
  Widget build(BuildContext context) {
    // Zone styling
    final zoneBg = status == true
        ? _greenBg
        : status == false
            ? _roseBg
            : _paper;
    final zoneBorder = status == true
        ? _green
        : status == false
            ? _rose
            : _line;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Answer zone
        Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: zoneBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: zoneBorder, width: 2),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: answer.isEmpty
                ? [
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 12,
                      ),
                      child: Text(
                        'Tap words below to build the sentence',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _slate,
                        ),
                      ),
                    ),
                  ]
                : answer.asMap().entries.map((e) {
                    final pos = e.key;
                    final idx = e.value;
                    return _Chip(
                      label: options[idx],
                      onTap: () => _removeChip(pos),
                      disabled: disabled,
                      borderColor: status == true
                          ? _green
                          : status == false
                              ? _rose
                              : _line,
                    );
                  }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // Divider label
        const Center(
          child: Text(
            'WORD BANK',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              color: _slate,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Chips zone
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: options.asMap().entries.map((e) {
            final idx = e.key;
            final used = answer.contains(idx);
            return _Chip(
              label: e.value,
              onTap: used || disabled ? null : () => _addChip(idx),
              disabled: used || disabled,
              used: used,
              borderColor: _line,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    required this.disabled,
    required this.borderColor,
    this.used = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool disabled;
  final Color borderColor;
  final bool used;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: used ? WordBank._chipZinc : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: used ? WordBank._chipZinc : borderColor,
              width: 2,
            ),
            boxShadow: used
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x14000000),
                      offset: Offset(0, 2),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: used ? const Color(0xFFD4D4D8) : WordBank._ink,
            ),
          ),
        ),
      ),
    );
  }
}

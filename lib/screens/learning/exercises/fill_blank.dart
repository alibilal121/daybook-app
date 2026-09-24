import 'package:flutter/material.dart';
import '../../../models/exercise.dart';
import '../../../widgets/db/db.dart';
import '../../../core/i18n/l10n.dart';

class FillBlankExercise extends StatefulWidget {
  final Exercise exercise;
  final ValueChanged<String> onSelect;

  const FillBlankExercise({
    super.key,
    required this.exercise,
    required this.onSelect,
  });

  @override
  State<FillBlankExercise> createState() => _FillBlankExerciseState();
}

class _FillBlankExerciseState extends State<FillBlankExercise> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final question = widget.exercise.question;
    final parts = question.split('___');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sentence with blank
        DbCard(
          padding: const EdgeInsets.all(DbSpace.x5),
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: DbType.titleLg.copyWith(
                color: c.text,
                fontSize: 22,
                height: 1.5,
              ),
              children: [
                if (parts.isNotEmpty) TextSpan(text: parts[0]),
                if (parts.length > 1)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: DbSpace.x2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x6,
                        vertical: DbSpace.x2,
                      ),
                      decoration: BoxDecoration(
                        color: c.info.withValues(alpha: 0.12),
                        borderRadius: DbRadius.rMd,
                        border: Border.all(color: c.info, width: 2),
                      ),
                      child: Text(
                        _controller.text.isEmpty ? '___' : _controller.text,
                        style: DbType.titleLg.copyWith(color: c.info, fontSize: 22),
                      ),
                    ),
                  ),
                if (parts.length > 1) TextSpan(text: parts[1]),
              ],
            ),
          ),
        ),
        const SizedBox(height: DbSpace.x6),

        // Input
        TextField(
          controller: _controller,
          focusNode: _focus,
          textAlign: TextAlign.center,
          style: DbType.titleLg.copyWith(color: c.text, fontSize: 18),
          decoration: InputDecoration(
            hintText: context.t('auto.type_your_answer'),
            contentPadding: const EdgeInsets.symmetric(vertical: DbSpace.x5),
            focusedBorder: OutlineInputBorder(
              borderRadius: DbRadius.rLg,
              borderSide: BorderSide(color: c.info, width: 2),
            ),
          ),
          onChanged: widget.onSelect,
          onSubmitted: widget.onSelect,
        ),
      ],
    );
  }
}

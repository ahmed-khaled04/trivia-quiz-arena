import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/question_pack.dart';

/// Opens the question form in a bottom sheet. Pass [initial] to edit an
/// existing question. Returns the new or edited question, or null when the
/// player closes the sheet without saving.
Future<PackQuestion?> showQuestionFormSheet(
  BuildContext context, {
  PackQuestion? initial,
}) {
  return showModalBottomSheet<PackQuestion>(
    context: context,
    // Lets the sheet grow above the keyboard.
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _QuestionForm(initial: initial),
  );
}

class _QuestionForm extends StatefulWidget {
  const _QuestionForm({this.initial});

  final PackQuestion? initial;

  @override
  State<_QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends State<_QuestionForm> {
  static const _letters = ['A', 'B', 'C', 'D'];

  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  final _optionControllers = [
    for (var i = 0; i < Validators.packOptionCount; i++)
      TextEditingController(),
  ];

  /// Index of the correct option, or null until the player picks one.
  int? _correctIndex;

  /// Error about the options as a group (repeated options, no answer).
  String? _optionsError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _textController.text = initial.text;
      for (var i = 0; i < _optionControllers.length; i++) {
        _optionControllers[i].text = initial.options[i];
      }
      _correctIndex = initial.correctIndex;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    // First the single fields (question text, each option not empty).
    final fieldsValid = _formKey.currentState!.validate();

    // Then the rules that need all four options together.
    final options = [for (final c in _optionControllers) c.text.trim()];
    final optionsError = Validators.packOptions(options, _correctIndex);
    setState(() => _optionsError = optionsError);

    if (!fieldsValid || optionsError != null) return;

    Navigator.of(context).pop(
      PackQuestion(
        // A new question gets a time-based id; an edited one keeps its id.
        id: widget.initial?.id ?? 'q${DateTime.now().microsecondsSinceEpoch}',
        text: _textController.text.trim(),
        options: options,
        correctIndex: _correctIndex!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: SingleChildScrollView(
        // Extra bottom padding keeps the button above the system bar.
        padding: EdgeInsets.fromLTRB(
          spacing.mdLg,
          0,
          spacing.mdLg,
          spacing.mdLg + MediaQuery.paddingOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initial == null ? 'New question' : 'Edit question',
                style: textTheme.titleLarge,
              ),
              SizedBox(height: spacing.md),
              TextFormField(
                controller: _textController,
                maxLines: 3,
                minLines: 1,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Question'),
                decoration: const InputDecoration(
                  hintText: 'Question',
                  prefixIcon: Icon(Icons.help_outline_rounded),
                ),
              ),
              SizedBox(height: spacing.md),
              Text('Answers', style: textTheme.titleMedium),
              Text(
                'Tap the circle next to the correct answer.',
                style: textTheme.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.sm),
              RadioGroup<int>(
                groupValue: _correctIndex,
                onChanged: (index) => setState(() => _correctIndex = index),
                child: Column(
                  children: [
                    for (var i = 0; i < _optionControllers.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: spacing.sm),
                        child: Row(
                          children: [
                            Radio<int>(value: i),
                            Expanded(
                              child: TextFormField(
                                controller: _optionControllers[i],
                                textInputAction:
                                    i == _optionControllers.length - 1
                                    ? TextInputAction.done
                                    : TextInputAction.next,
                                validator: (value) => Validators.required(
                                  value,
                                  fieldName: 'Option ${_letters[i]}',
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Option ${_letters[i]}',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (_optionsError != null) ...[
                Text(
                  _optionsError!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: context.colors.error,
                  ),
                ),
                SizedBox(height: spacing.sm),
              ],
              SizedBox(height: spacing.sm),
              FilledButton(
                onPressed: _save,
                child: const Text('Save question'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

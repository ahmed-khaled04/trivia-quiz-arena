import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/game/game_config.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../view_models/pack_editor_view_model.dart';
import '../widgets/empty_packs_view.dart';
import '../widgets/pack_question_tile.dart';
import '../widgets/question_form_sheet.dart';

/// Create or edit a question pack: title, description and its questions.
class PackEditView extends StatefulWidget {
  const PackEditView({super.key, this.packId});

  /// Pack to edit, or null to create a new one.
  final String? packId;

  @override
  State<PackEditView> createState() => _PackEditViewState();
}

class _PackEditViewState extends State<PackEditView> {
  static const _maxTitleLength = 40;
  static const _maxDescriptionLength = 120;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Created once here (not in build) so it survives rebuilds and rotation.
  late final PackEditorViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PackEditorViewModel(
      context.read(),
      context.read(),
      packId: widget.packId,
    );
    _vm.load().then((_) {
      // Fill the text fields with the loaded pack.
      final pack = _vm.original;
      if (pack != null) {
        _titleController.text = pack.title;
        _descriptionController.text = pack.description;
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final saved = await _vm.save(
      title: _titleController.text,
      description: _descriptionController.text,
    );
    if (!mounted) return;
    if (saved) {
      context.pop();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_vm.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _vm,
      child: Consumer<PackEditorViewModel>(
        builder: (context, vm, _) {
          final Widget body;
          if (vm.isLoading) {
            body = const Center(child: CircularProgressIndicator());
          } else if (!vm.isNew && vm.original == null) {
            // The pack could not be loaded.
            body = EmptyPacksView(
              icon: Icons.error_outline_rounded,
              title: 'Pack not available',
              message: vm.errorMessage ?? 'This pack no longer exists.',
              actionLabel: 'Go back',
              onAction: () => context.pop(),
            );
          } else {
            body = _buildForm(context, vm);
          }

          return Scaffold(
            appBar: AppBar(
              title: Text(vm.isNew ? 'New pack' : 'Edit pack'),
              actions: [
                TextButton(
                  onPressed: vm.isLoading || vm.isSaving ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
            body: body,
          );
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, PackEditorViewModel vm) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final questions = vm.questions;
    // Extra bottom padding keeps the last button above the system bar.
    final padding = EdgeInsets.fromLTRB(
      spacing.md,
      spacing.md,
      spacing.md,
      spacing.md + MediaQuery.paddingOf(context).bottom,
    );

    final details = [
      TextFormField(
        controller: _titleController,
        textInputAction: TextInputAction.next,
        maxLength: _maxTitleLength,
        validator: (value) => Validators.required(value, fieldName: 'Title'),
        decoration: const InputDecoration(
          hintText: 'Pack title',
          prefixIcon: Icon(Icons.title_rounded),
        ),
      ),
      SizedBox(height: spacing.sm),
      TextFormField(
        controller: _descriptionController,
        maxLength: _maxDescriptionLength,
        maxLines: 2,
        decoration: const InputDecoration(
          hintText: 'Description (optional)',
          prefixIcon: Icon(Icons.notes_rounded),
        ),
      ),
    ];

    final questionList = [
      Text('Questions (${questions.length})', style: textTheme.titleLarge),
      SizedBox(height: spacing.xs),
      Text(
        'A pack needs at least ${GameConfig.minQuestions} questions '
        'to be played.',
        style: textTheme.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
      SizedBox(height: spacing.smMd),
      if (questions.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: spacing.lg),
          child: Text(
            'No questions yet.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      for (var i = 0; i < questions.length; i++) ...[
        PackQuestionTile(
          number: i + 1,
          question: questions[i],
          onTap: () => _editQuestion(vm, i),
          onDelete: () => vm.removeQuestion(i),
        ),
        SizedBox(height: spacing.sm),
      ],
      SizedBox(height: spacing.sm),
      FilledButton.tonalIcon(
        onPressed: () => _addQuestion(vm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add question'),
      ),
    ];

    return Form(
      key: _formKey,
      // Wide: pack details on the left, questions on the right.
      child: context.isWideLayout
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: ListView(padding: padding, children: details),
                ),
                const VerticalDivider(),
                Expanded(
                  flex: 3,
                  child: ListView(padding: padding, children: questionList),
                ),
              ],
            )
          : ListView(
              padding: padding,
              children: [
                ...details,
                SizedBox(height: spacing.lg),
                ...questionList,
              ],
            ),
    );
  }

  Future<void> _addQuestion(PackEditorViewModel vm) async {
    final question = await showQuestionFormSheet(context);
    if (question != null) vm.addQuestion(question);
  }

  Future<void> _editQuestion(PackEditorViewModel vm, int index) async {
    final question = await showQuestionFormSheet(
      context,
      initial: vm.questions[index],
    );
    if (question != null) vm.updateQuestion(index, question);
  }
}

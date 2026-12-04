import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/placeholder_body.dart';

/// Create or edit a question pack (placeholder).
class PackEditView extends StatelessWidget {
  const PackEditView({super.key, this.packId});

  /// Pack to edit, or null to create a new one.
  final String? packId;

  @override
  Widget build(BuildContext context) {
    final isNew = packId == null;

    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'New pack' : 'Edit pack')),
      body: PlaceholderBody(
        description: isNew
            ? 'Create a new question pack.'
            : 'Edit pack "$packId".',
        actions: [
          PlaceholderAction('Save', () => context.pop(), primary: true),
        ],
      ),
    );
  }
}

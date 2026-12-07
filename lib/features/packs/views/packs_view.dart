import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../data/models/question_pack.dart';
import '../view_models/packs_view_model.dart';
import '../widgets/empty_packs_view.dart';
import '../widgets/pack_details_panel.dart';
import '../widgets/pack_list_tile.dart';

/// Packs tab: the player's own packs and the packs other players shared,
/// in two tabs.
class PacksView extends StatelessWidget {
  const PacksView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => PacksViewModel(context.read())..load(),
      child: const _PacksScreen(),
    );
  }
}

class _PacksScreen extends StatelessWidget {
  const _PacksScreen();

  /// Opens the pack editor ([packId] null = new pack) and reloads the lists
  /// when the player comes back, so saved changes show up.
  Future<void> _openEditor(BuildContext context, [String? packId]) async {
    final vm = context.read<PacksViewModel>();
    await context.push(AppRoutes.packEditFor(packId));
    await vm.load();
  }

  /// Opens the preview of a shared pack. The preview pops with true when the
  /// player taps Download, and the pack is then copied into "My Packs".
  Future<void> _openPreview(BuildContext context, QuestionPack pack) async {
    final vm = context.read<PacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final download = await context.push<bool>(
      AppRoutes.packPreview,
      extra: pack,
    );
    if (download != true) return;

    final ok = await vm.downloadPack(pack);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '"${pack.title}" was added to My Packs.'
              : "Couldn't download the pack.",
        ),
      ),
    );
  }

  Future<void> _sharePack(BuildContext context, QuestionPack pack) async {
    final vm = context.read<PacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showConfirmDialog(
      context,
      title: 'Share "${pack.title}"?',
      message: 'Every player will be able to see and play this pack.',
      confirmLabel: 'Share',
    );
    if (!confirmed) return;

    final ok = await vm.sharePack(pack.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? '"${pack.title}" is now shared.' : "Couldn't share the pack.",
        ),
      ),
    );
  }

  Future<void> _deletePack(BuildContext context, QuestionPack pack) async {
    final vm = context.read<PacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete "${pack.title}"?',
      message: 'The pack and its questions will be removed for good.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    final ok = await vm.deletePack(pack.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? '"${pack.title}" was deleted.' : "Couldn't delete the pack.",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PacksViewModel>();
    final hasData = vm.myPacks.isNotEmpty || vm.sharedPacks.isNotEmpty;

    final Widget body;
    if (vm.isLoading && !hasData) {
      body = const Center(child: CircularProgressIndicator());
    } else if (vm.errorMessage != null && !hasData) {
      body = EmptyPacksView(
        icon: Icons.cloud_off_rounded,
        title: 'Something went wrong',
        message: vm.errorMessage!,
        actionLabel: 'Try again',
        onAction: vm.load,
      );
    } else {
      final wide = context.isWideLayout;
      final tabs = TabBarView(
        children: [
          _PackList(
            packs: vm.myPacks,
            // Wide: tapping selects the pack and shows it on the right.
            // Phone: tapping opens the editor.
            onTap: (pack) =>
                wide ? vm.selectPack(pack.id) : _openEditor(context, pack.id),
            selectedId: wide ? vm.selectedPack?.id : null,
            onShare: (pack) => _sharePack(context, pack),
            onDelete: (pack) => _deletePack(context, pack),
            empty: EmptyPacksView(
              icon: Icons.collections_bookmark_outlined,
              title: 'No packs yet',
              message: 'Create your own questions and play them with friends.',
              actionLabel: 'Create a pack',
              onAction: () => _openEditor(context),
            ),
          ),
          _PackList(
            packs: vm.sharedPacks,
            onTap: (pack) => _openPreview(context, pack),
            empty: const EmptyPacksView(
              icon: Icons.public_off_rounded,
              title: 'No shared packs',
              message: 'Packs that other players share will show up here.',
            ),
          ),
        ],
      );

      body = wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 2, child: tabs),
                const VerticalDivider(),
                Expanded(
                  flex: 3,
                  child: PackDetailsPanel(
                    pack: vm.selectedPack,
                    onEdit: (pack) => _openEditor(context, pack.id),
                  ),
                ),
              ],
            )
          : tabs;
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Question packs'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'My Packs'),
              Tab(text: 'Shared'),
            ],
          ),
        ),
        body: body,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New pack'),
        ),
      ),
    );
  }
}

/// A pull-to-refresh list of packs, or [empty] when there are none.
class _PackList extends StatelessWidget {
  const _PackList({
    required this.packs,
    required this.onTap,
    required this.empty,
    this.onShare,
    this.onDelete,
    this.selectedId,
  });

  final List<QuestionPack> packs;

  /// Id of the highlighted pack (wide layout only).
  final String? selectedId;

  /// Called with the tapped pack; null makes the tiles read-only.
  final void Function(QuestionPack pack)? onTap;
  final Widget empty;

  /// Menu actions for the player's own packs; null hides them.
  final void Function(QuestionPack pack)? onShare;
  final void Function(QuestionPack pack)? onDelete;

  @override
  Widget build(BuildContext context) {
    if (packs.isEmpty) return empty;

    final spacing = context.spacing;
    final accents = context.quizColors.categoryAccents;
    final vm = context.read<PacksViewModel>();

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView.separated(
        // Extra bottom padding so the last tile is not hidden by the button.
        padding: EdgeInsets.fromLTRB(
          spacing.md,
          spacing.md,
          spacing.md,
          spacing.xl * 3,
        ),
        itemCount: packs.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing.smMd),
        itemBuilder: (context, index) {
          final pack = packs[index];
          return PackListTile(
            pack: pack,
            accent: accents[index % accents.length],
            selected: pack.id == selectedId,
            onTap: onTap == null ? null : () => onTap!(pack),
            onShare: onShare == null ? null : () => onShare!(pack),
            onDelete: onDelete == null ? null : () => onDelete!(pack),
          );
        },
      ),
    );
  }
}

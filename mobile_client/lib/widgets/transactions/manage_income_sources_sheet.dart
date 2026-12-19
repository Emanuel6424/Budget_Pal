import 'package:budget_pal/models/income_source.dart';
import 'package:budget_pal/providers/income_source_provider.dart';
import 'package:budget_pal/providers/user_provider.dart';
import 'package:budget_pal/util/https_methods.dart';
import 'package:budget_pal/widgets/common/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Future<void> showManageIncomeSourcesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const ManageIncomeSourcesSheet(),
  );
}

class ManageIncomeSourcesSheet extends StatefulWidget {
  const ManageIncomeSourcesSheet({super.key});

  @override
  State<ManageIncomeSourcesSheet> createState() =>
      _ManageIncomeSourcesSheetState();
}

class _ManageIncomeSourcesSheetState extends State<ManageIncomeSourcesSheet> {
  final TextEditingController _addController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<IncomeSourceProvider>().clearActionError();
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _addController.text.trim();
    final userId = context.read<UserProvider>().userId;
    if (name.isEmpty || userId == null) return;
    final created = await context.read<IncomeSourceProvider>().add(
      userId,
      name,
    );
    if (created != null && mounted) _addController.clear();
  }

  Future<void> _rename(IncomeSource source) async {
    final userId = context.read<UserProvider>().userId;
    final provider = context.read<IncomeSourceProvider>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: source.name),
    );
    if (name == null || userId == null) return;
    await provider.rename(userId, source.id, name);
  }

  Future<void> _delete(IncomeSource source) async {
    final userId = context.read<UserProvider>().userId;
    final provider = context.read<IncomeSourceProvider>();
    final userProvider = context.read<UserProvider>();
    final confirmed = await showDeleteConfirmationDialog(
      context,
      title: 'Delete Income Source',
      message:
          'Delete "${source.name}"? Transactions that used it will be kept but lose their tag.',
    );
    if (!confirmed || userId == null) return;
    final ok = await provider.remove(userId, source.id);
    final user = userProvider.user;
    if (ok && user != null) {
      // Refresh transactions so deleted tags disappear right away.
      final updated = await HttpsMethods().getUserByEmail(user.email);
      if (updated != null) userProvider.setUser(updated);
    }
  }

  Widget _list(IncomeSourceProvider provider, UserProvider userProvider) {
    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (provider.loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(provider.loadError!),
            TextButton(
              onPressed: () {
                final userId = userProvider.userId;
                if (userId != null) provider.load(userId);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (provider.sources.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('No income sources yet. Add one above.')),
      );
    }
    return Flexible(
      child: ListView(
        shrinkWrap: true,
        children: provider.sources
            .map(
              (source) => ListTile(
                title: Text(source.name),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Rename',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _rename(source),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(source),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncomeSourceProvider>();
    final userProvider = context.watch<UserProvider>();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Income sources',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _addController,
                      decoration: const InputDecoration(
                        labelText: 'New source name',
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _add(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: _add, child: const Text('Add')),
                ],
              ),
              if (provider.actionError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    provider.actionError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              _list(provider, userProvider),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  final String initial;
  const _NameDialog({required this.initial});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename income source'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

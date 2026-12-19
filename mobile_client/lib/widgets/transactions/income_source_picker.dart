import 'package:budget_pal/providers/income_source_provider.dart';
import 'package:budget_pal/providers/user_provider.dart';
import 'package:budget_pal/widgets/transactions/manage_income_sources_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Optional income source dropdown with a "Manage" button.
///
/// [allowNone] is false when the backend cannot clear an existing source
/// (editing an INCOME transaction that already has one).
class IncomeSourcePicker extends StatelessWidget {
  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final bool allowNone;

  const IncomeSourcePicker({
    super.key,
    required this.selectedId,
    required this.onChanged,
    this.allowNone = true,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncomeSourceProvider>();
    final manageButton = TextButton(
      onPressed: () => showManageIncomeSourcesSheet(context),
      child: const Text('Manage'),
    );

    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Loading income sources...'),
          ],
        ),
      );
    }

    if (provider.loadError != null) {
      return Row(
        children: [
          Expanded(child: Text(provider.loadError!)),
          TextButton(
            onPressed: () {
              final userId = context.read<UserProvider>().userId;
              if (userId != null) provider.load(userId);
            },
            child: const Text('Retry'),
          ),
        ],
      );
    }

    if (provider.sources.isEmpty) {
      return Row(
        children: [
          const Expanded(child: Text('No income sources yet')),
          TextButton(
            onPressed: () => showManageIncomeSourcesSheet(context),
            child: const Text('Add one'),
          ),
        ],
      );
    }

    final value = provider.sources.any((s) => s.id == selectedId)
        ? selectedId
        : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: DropdownButtonFormField<int?>(
            key: ValueKey('income-source-$value'),
            value: value,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Income source (optional)',
              helperText: allowNone
                  ? null
                  : 'A source can be changed, not removed.',
            ),
            items: [
              if (allowNone)
                const DropdownMenuItem<int?>(value: null, child: Text('None')),
              ...provider.sources.map(
                (s) => DropdownMenuItem<int?>(value: s.id, child: Text(s.name)),
              ),
            ],
            onChanged: onChanged,
          ),
        ),
        Padding(padding: const EdgeInsets.only(top: 8), child: manageButton),
      ],
    );
  }
}

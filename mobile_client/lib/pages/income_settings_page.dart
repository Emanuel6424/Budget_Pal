import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/income_settings.dart';
import '../providers/income_settings_provider.dart';
import '../providers/user_provider.dart';

// Digits with an optional dot and at most 2 decimals.
final RegExp _moneyInput = RegExp(r'^\d+(\.\d{1,2})?$');

class IncomeSettingsPage extends StatefulWidget {
  const IncomeSettingsPage({super.key});

  @override
  State<IncomeSettingsPage> createState() => _IncomeSettingsPageState();
}

class _IncomeSettingsPageState extends State<IncomeSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _annualController = TextEditingController();
  final _takeHomeController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'en_US', symbol: '\$');
  final _plainFormat = NumberFormat('0.00', 'en_US');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _annualController.dispose();
    _takeHomeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final userId = context.read<UserProvider>().userId;
    if (userId == null) return;
    final provider = context.read<IncomeSettingsProvider>();
    await provider.load(userId);
    if (!mounted) return;
    _fillFields(provider.settings);
  }

  void _fillFields(IncomeSettings? settings) {
    if (settings == null) return;
    _annualController.text = _plainFormat.format(settings.annualGross);
    _takeHomeController.text = _plainFormat.format(settings.monthlyTakeHome);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = context.read<UserProvider>().userId;
    if (userId == null) return;
    final provider = context.read<IncomeSettingsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await provider.save(
      userId,
      double.parse(_annualController.text),
      double.parse(_takeHomeController.text),
    );
    if (!mounted) return;
    if (ok) {
      _fillFields(provider.settings);
      messenger.showSnackBar(const SnackBar(content: Text('Income saved')));
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(provider.saveError ?? 'Could not save.')),
      );
    }
  }

  String? _validateMoney(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Required';
    if (!_moneyInput.hasMatch(text)) {
      return 'Enter a number with up to 2 decimals';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final userId = context.watch<UserProvider>().userId;
    final provider = context.watch<IncomeSettingsProvider>();

    Widget body;
    if (userId == null) {
      body = const Center(child: Text('Log in to manage your income.'));
    } else if (provider.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.loadError != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.loadError!),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    } else {
      final settings = provider.settings;
      body = SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (settings == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Set your income to get started.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              _moneyField(_annualController, 'Annual gross income'),
              const SizedBox(height: 16),
              _moneyField(_takeHomeController, 'Monthly take-home'),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Monthly gross'),
                child: Text(
                  settings == null
                      ? '—'
                      : _currencyFormat.format(settings.monthlyGross),
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: provider.isSaving ? null : _save,
                  child: provider.isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Income', style: textTheme.headlineMedium),
              const SizedBox(height: 20),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  Widget _moneyField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label, prefixText: '\$ '),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      validator: _validateMoney,
    );
  }
}

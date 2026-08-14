import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../providers/settings_provider.dart';

Future<void> showTaxSettingsDialog(BuildContext context) {
  return showDialog(context: context, builder: (_) => const TaxSettingsDialog());
}

class TaxSettingsDialog extends StatefulWidget {
  const TaxSettingsDialog({super.key});

  @override
  State<TaxSettingsDialog> createState() => _TaxSettingsDialogState();
}

class _TaxSettingsDialogState extends State<TaxSettingsDialog> {
  late final TextEditingController _taxController;
  late final TextEditingController _pwdController;
  late final TextEditingController _seniorController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _taxController = TextEditingController(text: _trim(settings.taxRate * 100));
    _pwdController = TextEditingController(text: _trim(settings.pwdDiscountRate * 100));
    _seniorController = TextEditingController(text: _trim(settings.seniorDiscountRate * 100));
  }

  String _trim(double value) {
    return value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();
  }

  @override
  void dispose() {
    _taxController.dispose();
    _pwdController.dispose();
    _seniorController.dispose();
    super.dispose();
  }

  double? _parsePercent(String text) {
    final value = double.tryParse(text.trim());
    if (value == null || value < 0 || value > 100) return null;
    return value / 100;
  }

  Future<void> _submit() async {
    final taxRate = _parsePercent(_taxController.text);
    final pwdRate = _parsePercent(_pwdController.text);
    final seniorRate = _parsePercent(_seniorController.text);
    if (taxRate == null || pwdRate == null || seniorRate == null) {
      setState(() => _error = 'Enter valid percentages between 0 and 100');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final settings = context.read<SettingsProvider>();
    final ok = await Future.wait([
      settings.updateTaxRate(taxRate),
      settings.updateDiscountRates(pwdRate: pwdRate, seniorRate: seniorRate),
    ]).then((results) => results.every((r) => r));
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = 'Failed to save. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Store Settings'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Sales tax (%)',
              controller: _taxController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'PWD discount (%)',
              controller: _pwdController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Senior Citizen discount (%)',
              controller: _seniorController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        AppButton(label: 'Save', loading: _saving, onPressed: _submit),
      ],
    );
  }
}

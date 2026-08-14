import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/employee.dart';
import '../providers/employee_provider.dart';

Future<void> showEmployeeFormDialog(BuildContext context) {
  return showDialog(context: context, builder: (_) => const EmployeeFormDialog());
}

class EmployeeFormDialog extends StatefulWidget {
  const EmployeeFormDialog({super.key});

  @override
  State<EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  EmployeeRole _role = EmployeeRole.cashier;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<EmployeeProvider>().createEmployee(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          role: _role,
          phone: _phoneController.text.trim(),
        );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Employee'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Full Name',
                controller: _nameController,
                validator: (v) => Validators.required(v, field: 'Full name'),
              ),
              const SizedBox(height: 12),
              AppTextField(label: 'Email', controller: _emailController, validator: Validators.email),
              const SizedBox(height: 12),
              AppTextField(label: 'Temporary Password', controller: _passwordController, validator: Validators.password),
              const SizedBox(height: 12),
              AppTextField(label: 'Phone (optional)', controller: _phoneController),
              const SizedBox(height: 12),
              DropdownButtonFormField<EmployeeRole>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: [
                  for (final role in EmployeeRole.values) DropdownMenuItem(value: role, child: Text(role.label)),
                ],
                onChanged: (v) => setState(() => _role = v ?? EmployeeRole.cashier),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        AppButton(label: 'Create', loading: _saving, onPressed: _submit),
      ],
    );
  }
}

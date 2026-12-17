import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/visit.dart';
import '../cubit/visits_cubit.dart';

/// Form to log one visit. The screen owns the form fields and closes itself
/// when the save succeeds.
class VisitFormScreen extends StatefulWidget {
  const VisitFormScreen({super.key});

  @override
  State<VisitFormScreen> createState() => _VisitFormScreenState();
}

class _VisitFormScreenState extends State<VisitFormScreen> {
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  VisitOutcome? _outcome;
  bool _saving = false;
  bool _showValidationErrors = false;
  String? _saveError;

  @override
  void dispose() {
    _shopNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? get _shopNameError =>
      _showValidationErrors && _shopNameController.text.trim().isEmpty
      ? 'Enter the shop name'
      : null;

  String? get _outcomeError =>
      _showValidationErrors && _outcome == null ? 'Choose an outcome' : null;

  Future<void> _save() async {
    if (_saving) return;
    if (_shopNameController.text.trim().isEmpty || _outcome == null) {
      setState(() => _showValidationErrors = true);
      return;
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });

    final saved = await context.read<VisitsCubit>().saveVisit(
      shopName: _shopNameController.text,
      outcome: _outcome!,
      note: _noteController.text,
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      _saveError = 'Could not save the visit on this phone. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              'Shop details',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('shopNameField'),
              controller: _shopNameController,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Shop name',
                hintText: 'e.g. Corner Bakery',
                prefixIcon: const Icon(Icons.storefront_outlined),
                errorText: _shopNameError,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 24),
            Text(
              'Outcome',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final outcome in VisitOutcome.values)
                  ChoiceChip(
                    label: Text(outcome.label),
                    selected: _outcome == outcome,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _outcome = outcome),
                  ),
              ],
            ),
            if (_outcomeError != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: errorColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _outcomeError!,
                    style: TextStyle(
                      color: errorColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Note',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('noteField'),
              controller: _noteController,
              enabled: !_saving,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Anything useful for the next visit',
                alignLabelWithHint: true,
              ),
            ),
            if (_saveError != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer.withValues(
                    alpha: 0.6,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: errorColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _saveError!,
                        style: TextStyle(
                          color: errorColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('Save'),
                      ],
                    ),
            ),
            const SizedBox(height: 10),
            Text(
              'The visit is saved on this phone first, then synced in the '
              'background.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

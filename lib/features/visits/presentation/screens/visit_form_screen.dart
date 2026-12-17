import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/visit.dart';
import '../cubit/visits_cubit.dart';
import '../cubit/visits_state.dart';

/// Form to log one visit. The screen closes itself when the save succeeds.
class VisitFormScreen extends StatelessWidget {
  const VisitFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<VisitsCubit, VisitsState>(
      listenWhen: (previous, current) =>
          previous.formStatus != VisitFormStatus.saved &&
          current.formStatus == VisitFormStatus.saved,
      listener: (context, state) => Navigator.of(context).pop(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Log a visit')),
        body: SafeArea(
          child: BlocBuilder<VisitsCubit, VisitsState>(
            builder: (context, state) {
              final cubit = context.read<VisitsCubit>();
              final saving = state.formStatus == VisitFormStatus.saving;
              final errorColor = Theme.of(context).colorScheme.error;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    key: const Key('shopNameField'),
                    enabled: !saving,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Shop name',
                      errorText: state.shopNameError,
                    ),
                    onChanged: cubit.shopNameChanged,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Outcome',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final outcome in VisitOutcome.values)
                        ChoiceChip(
                          label: Text(outcome.label),
                          selected: state.outcome == outcome,
                          onSelected: saving
                              ? null
                              : (_) => cubit.outcomeChanged(outcome),
                        ),
                    ],
                  ),
                  if (state.outcomeError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      state.outcomeError!,
                      style: TextStyle(color: errorColor, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('noteField'),
                    enabled: !saving,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      alignLabelWithHint: true,
                    ),
                    onChanged: cubit.noteChanged,
                  ),
                  if (state.formErrorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      state.formErrorMessage!,
                      style: TextStyle(color: errorColor),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('saveButton'),
                    onPressed: saving ? null : cubit.saveVisit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

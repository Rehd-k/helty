import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:helty/src/core/responsive.dart';
import 'package:helty/src/doctor/completed/widgets/completed_encounter_scope.dart';
import 'package:helty/src/doctor/encounter/widgets/triage_assessment_panel.dart';
import 'package:helty/src/services/waiting_patient_service.dart';

@RoutePage()
class CompletedEncounterExaminationTab extends StatefulWidget {
  const CompletedEncounterExaminationTab({super.key});

  @override
  State<CompletedEncounterExaminationTab> createState() =>
      _CompletedEncounterExaminationTabState();
}

class _CompletedEncounterExaminationTabState
    extends State<CompletedEncounterExaminationTab> {
  final _waitingPatientService = WaitingPatientService();
  String? _loadedFor;
  String? _triageAssessment;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final encounterId = CompletedEncounterScope.of(context)?.encounter.id;
    if (encounterId == null || encounterId.isEmpty || encounterId == _loadedFor) {
      return;
    }
    _loadedFor = encounterId;
    _loadTriageAssessment(encounterId);
  }

  Future<void> _loadTriageAssessment(String encounterId) async {
    try {
      final list = await _waitingPatientService.fetchVitalsByEncounter(
        encounterId,
      );
      if (!mounted || _loadedFor != encounterId) return;
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      String? notes;
      for (final vitals in list) {
        final value = vitals.notes?.trim();
        if (value != null && value.isNotEmpty) {
          notes = value;
          break;
        }
      }
      setState(() => _triageAssessment = notes);
    } catch (_) {
      // Triage assessment is optional on a completed examination.
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = CompletedEncounterScope.of(context);
    if (scope == null) {
      return const Center(child: Text('Encounter context not available'));
    }
    final e = scope.encounter;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final content = e.examinationNotes?.isNotEmpty == true
        ? e.examinationNotes!
        : 'No examination notes recorded.';

    return ResponsiveBody(
      center: false,
      expand: false,
      builder: (context, bp) => SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TriageAssessmentPanel(assessment: _triageAssessment),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                content,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

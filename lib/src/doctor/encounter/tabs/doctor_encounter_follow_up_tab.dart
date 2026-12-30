import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helty/src/nurses/inpatients/widgets/inpatient_chart_table.dart';
import 'package:helty/src/nurses/inpatients/widgets/inpatient_metrics.dart';
import 'package:helty/src/nurses/inpatients/widgets/section_card.dart';
import 'package:helty/src/doctor/encounter/doctor_encounter_view_screen.dart';
import 'package:helty/src/doctor/encounter/encounter_amend_helper.dart';
import 'package:helty/src/doctor/encounter/encounter_tab_reload.dart';
import 'package:helty/src/helper/app_timezone.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/doctor/encounter/widgets/encounter_tab_scroll_shell.dart';
import 'package:helty/src/providers/auth_provider.dart';
import 'package:helty/src/services/appointment_service.dart';
import 'package:helty/src/services/encounter_service.dart';

@RoutePage()
class DoctorEncounterFollowUpTab extends ConsumerStatefulWidget {
  const DoctorEncounterFollowUpTab({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<DoctorEncounterFollowUpTab> createState() =>
      _DoctorEncounterFollowUpTabState();
}

class _DoctorEncounterFollowUpTabState
    extends ConsumerState<DoctorEncounterFollowUpTab> {
  final _encounterService = EncounterService();
  final _appointmentService = AppointmentService();
  DateTime? _followUpDate;
  String? _followUpAppointmentId;
  final _instructionsCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  bool _loading = false;
  bool _loaded = false;
  bool _loadScheduled = false;
  int _lastReloadGeneration = 0;

  @override
  void dispose() {
    _instructionsCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reloadEncounterTabIfTemplateApplied(
      context: context,
      lastReloadGeneration: _lastReloadGeneration,
      updateLastReloadGeneration: (v) => _lastReloadGeneration = v,
      loaded: _loaded,
      reload: _load,
    );
    if (!_loadScheduled) {
      _loadScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  Future<void> _load() async {
    final scope = EncounterScope.of(context);
    if (scope == null) return;
    try {
      final enc = await _encounterService.getById(scope.encounterId);
      if (!mounted) return;
      if (enc != null) {
        _followUpAppointmentId = enc.followUpAppointmentId;
        var appt = enc.followUpAppointment;
        if (appt == null &&
            enc.followUpAppointmentId != null &&
            enc.followUpAppointmentId!.isNotEmpty) {
          try {
            appt = await _appointmentService.getAppointmentById(
              enc.followUpAppointmentId!,
            );
          } catch (_) {}
        }
        if (appt != null) {
          _followUpAppointmentId = appt.id;
          _followUpDate = AppTimezone.toLocal(appt.appointmentDate);
          _instructionsCtrl.text = appt.notes ?? '';
          _referralCtrl.text = appt.referral ?? '';
        } else {
          if (enc.followUpDate != null) {
            _followUpDate = DateTime.tryParse(enc.followUpDate!);
          }
          _instructionsCtrl.text = enc.followUpInstructions ?? '';
          _referralCtrl.text = enc.referral ?? '';
        }
      }
      setState(() => _loaded = true);
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _save() async {
    final scope = EncounterScope.of(context);
    if (scope == null) return;
    final staff = ref.read(currentStaffProvider);
    final staffId = scope.doctorId ?? staff?.id;
    final actorId = staff?.id;

    setState(() => _loading = true);
    try {
      final enc = await _encounterService.saveFollowUp(
        status: 'SCHEDULED',
        encounterId: scope.encounterId,
        patientId: scope.patientId,
        followUpDate: _followUpDate,
        notes: _instructionsCtrl.text.trim().isEmpty
            ? null
            : _instructionsCtrl.text.trim(),
        referral: _referralCtrl.text.trim().isEmpty
            ? null
            : _referralCtrl.text.trim(),
        staffId: staffId,
        createdById: actorId,
        followUpAppointmentId: _followUpAppointmentId,
        updatedById: actorId,
      );
      if (!mounted) return;
      _followUpAppointmentId = enc.followUpAppointmentId;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Follow-up saved')));
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      showEncounterEditErrorSnackBar(context, e);
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scope = EncounterScope.of(context);
    if (scope == null) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(child: Text('Encounter context not available')),
      );
    }

    if (!_loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final readOnly = !scope.canEdit;

    return EncounterTabScrollShell(
      embedded: widget.embedded,
      child: AbsorbPointer(
        absorbing: readOnly,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.embedded) ...[
              InpatientTabToolbar(
                icon: Icons.event_available_outlined,
                iconColor: InpatientMetrics.waitGreen,
                title: 'Follow-up',
                subtitle: 'Next visit and referrals',
                actions: [
                  if (!readOnly)
                    FilledButton.icon(
                      onPressed: _loading ? null : _save,
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined, size: 16),
                      label: const Text('Save follow-up'),
                      style: inpatientCompactFill(),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            SectionCard(
              title: 'Follow-up plan',
              subtitle: 'Date, instructions, and referral',
              icon: Icons.event_available_outlined,
              iconColor: InpatientMetrics.waitGreen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Follow-up date & time',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    title: Text(
                      _followUpDate == null
                          ? 'Select date & time'
                          : DateFormatter.dateTime(_followUpDate!),
                    ),
                    trailing: const Icon(Icons.event_available_outlined),
                    onTap: () async {
                      final initial =
                          _followUpDate ??
                          DateTime.now().add(const Duration(days: 7));
                      final date = await showDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date == null || !mounted) return;
                      if (!context.mounted) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(initial),
                      );
                      if (time == null || !mounted) return;
                      setState(() {
                        _followUpDate = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _instructionsCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Follow-up instructions',
                      border: OutlineInputBorder(),
                      hintText: 'e.g. Review LFT, continue medications',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _referralCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Referral (if needed)',
                      border: OutlineInputBorder(),
                      hintText: 'e.g. Refer to Cardiology',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!readOnly && widget.embedded)
                    FilledButton.icon(
                      onPressed: _loading ? null : _save,
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined, size: 16),
                      label: const Text('Save follow-up'),
                      style: inpatientCompactFill(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

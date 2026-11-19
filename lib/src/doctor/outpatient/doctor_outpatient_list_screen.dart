import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helty/app_router.gr.dart';
import 'package:helty/src/core/responsive.dart';
import 'package:helty/src/motion/motion.dart';
import 'package:helty/src/models/encounter_model.dart';
import 'package:helty/src/paitients/patient_model.dart';
import 'package:helty/src/paitients/patient_service.dart';
import 'package:helty/src/providers/auth_provider.dart';
import 'package:helty/src/services/encounter_service.dart';

import '../../widgets/appointments_calendar.dart';
import '../../widgets/date.filter.dart';

@RoutePage()
class DoctorOutpatientListScreen extends ConsumerStatefulWidget {
  const DoctorOutpatientListScreen({super.key});

  @override
  ConsumerState<DoctorOutpatientListScreen> createState() =>
      _DoctorOutpatientListScreenState();
}

class _DoctorOutpatientListScreenState
    extends ConsumerState<DoctorOutpatientListScreen> {
  final _encounterService = EncounterService();
  final _patientService = PatientService();

  DateTime? _fromDate = DateTime.now();
  DateTime? _toDate = DateTime.now();
  List<EncounterModel> _encounters = [];
  Map<String, Patient?> _patients = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final staff = ref.read(authProvider).staff;
      final doctorId = staff?.id ?? staff?.staffId ?? 'DOC-1';
      final list = await _encounterService.fetchOutpatientEncounters(
        doctorId: doctorId,
        fromDate: _fromDate,
        toDate: _toDate,
      );
      final patientIds = list.map((e) => e.patientId).toSet().toList();
      final Map<String, Patient?> patients = {};
      for (final id in patientIds) {
        try {
          patients[id] = await _patientService.getPatientById(id);
        } catch (_) {
          patients[id] = null;
        }
      }
      if (!mounted) return;
      setState(() {
        _encounters = list;
        _patients = patients;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ResponsiveBody(
      center: false,
      builder: (context, bp) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeltyEntrance(
            child: Text(
              'My Appointments',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Outpatient list — click a row to open encounter.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FromToDateFilter(
            doRefresh: () => _load(),
            dateFilter: true,
            colorful: true,
            onFilterChanged:
                (String query, String category, DateTime? from, DateTime? to) {
                  setState(() {
                    _fromDate = from;
                    _toDate = to;
                  });
                  _load();
                },
          ),
          const SizedBox(height: 24),
          Expanded(
            child: bp.isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppointmentsCalendarCard(),
                      const SizedBox(height: 16),
                      Expanded(child: _listBody(context, bp, colorScheme)),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _listBody(context, bp, colorScheme)),
                      const SizedBox(width: 16),
                      const SizedBox(
                        width: 340,
                        child: SingleChildScrollView(
                          child: AppointmentsCalendarCard(),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _listBody(
    BuildContext context,
    AppBreakpoints bp,
    ColorScheme colorScheme,
  ) {
    if (_loading) {
      return const HeltySkeleton.list();
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _error!,
              style: TextStyle(color: colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    return _buildTable(context, bp);
  }

  Widget _buildTable(BuildContext context, AppBreakpoints bp) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ResponsiveDataTable(
      child: Column(
        children: [
          if (!bp.isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.03),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  _headerCell('PATIENT NAME'),
                  _headerCell('AGE'),
                  _headerCell('APPOINTMENT TIME'),
                  _headerCell('STATUS'),
                  _headerCell('VISIT TYPE'),
                  _headerCell('INSURANCE'),
                ],
              ),
            ),
          Divider(
            height: 1,
            color: colorScheme.outline.withValues(alpha: 0.12),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _encounters.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: colorScheme.outline.withValues(alpha: 0.06),
              ),
              itemBuilder: (context, index) {
                final enc = _encounters[index];
                final patient = _patients[enc.patientId];
                final name = patient != null
                    ? patient.displayName
                    : 'Patient ${enc.patientId}';
                final age = patient != null
                    ? '${DateTime.now().year - patient.dob.year} yrs'
                    : '—';
                final status = enc.status == 'waiting'
                    ? 'Waiting'
                    : enc.status == 'in_consultation'
                    ? 'In Consultation'
                    : 'Done';
                final statusColor = enc.status == 'waiting'
                    ? Colors.orange
                    : enc.status == 'in_consultation'
                    ? colorScheme.primary
                    : Colors.green;

                if (bp.isMobile) {
                  return InkWell(
                    onTap: () => _openEncounter(context, enc),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$age • ${_formatTime(enc.startedAt)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  status,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (enc.visitType != null) Text(enc.visitType!),
                              if (enc.insurance != null) Text(enc.insurance!),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return InkWell(
                  onTap: () => _openEncounter(context, enc),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            age,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.8,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            _formatTime(enc.startedAt),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.8,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              status,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            enc.visitType ?? '—',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.8,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            enc.insurance ?? '—',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerCell(String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.4,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  String _formatTime(DateTime d) {
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  void _openEncounter(BuildContext context, EncounterModel enc) {
    context.router.push(
      DoctorEncounterViewRoute(encounterId: enc.id, patientId: enc.patientId),
    );
  }
}

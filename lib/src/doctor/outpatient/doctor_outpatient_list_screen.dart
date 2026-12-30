import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helty/app_router.gr.dart';
import 'package:helty/src/core/errors/user_facing_error.dart';
import 'package:helty/src/core/responsive.dart';
import 'package:helty/src/doctor/outpatient/appointment_visit_row.dart';
import 'package:helty/src/doctor/widgets/start_encounter_dialog.dart';
import 'package:helty/src/helper/app_timezone.dart';
import 'package:helty/src/helper/theme.dart';
import 'package:helty/src/models/appointment_model.dart';
import 'package:helty/src/models/consultation_credit_model.dart';
import 'package:helty/src/models/consultation_credit_utils.dart';
import 'package:helty/src/models/patient_vitals_model.dart';
import 'package:helty/src/models/staff_model.dart';
import 'package:helty/src/motion/motion.dart';
import 'package:helty/src/providers/auth_provider.dart';
import 'package:helty/src/services/appointment_service.dart';
import 'package:helty/src/services/encounter_service.dart';
import 'package:helty/src/services/invoice_service.dart';
import 'package:helty/src/widgets/helty_surface.dart';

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
  static const _pageSize = 20;

  final _appointmentService = AppointmentService();
  final _encounterService = EncounterService();
  final _invoiceService = InvoiceService();

  DateTime _fromDate = AppTimezone.startOfDay();
  DateTime _toDate = AppTimezone.endOfDay();
  int _filterGeneration = 0;
  int _calendarRefresh = 0;

  List<Appointment> _appointments = [];
  int _total = 0;
  int _skip = 0;
  int _loadGeneration = 0;
  bool _loading = true;
  String? _error;
  String? _busyId;
  late bool _showAll;

  String get _staffId => ref.read(authProvider).staff?.id ?? '';

  /// Only physicians have a personal list; admins and CMD see everyone.
  bool get _hasPersonalList {
    final staff = ref.read(authProvider).staff;
    if (staff == null || staff.id.isEmpty) return false;
    final role = staff.staffRole.toUpperCase();
    if (role == 'SUPER_ADMIN' || role == 'CMD') return false;
    return staff.accountType == AccountType.physician;
  }

  String? get _doctorFilter => _showAll ? null : _staffId;

  @override
  void initState() {
    super.initState();
    _showAll = !_hasPersonalList;
    _load();
  }

  Future<void> _load({bool reset = false, bool silent = false}) async {
    if (reset) _skip = 0;
    final generation = ++_loadGeneration;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final page = await _appointmentService.findAll(
        skip: _skip,
        take: _pageSize,
        fromDate: _fromDate,
        toDate: _toDate,
        staffId: _doctorFilter,
        includeUnassigned: true,
        excludeCancelled: true,
        order: 'asc',
      );
      if (!mounted || generation != _loadGeneration) return;
      if (page.items.isEmpty && _skip > 0) {
        _skip = 0;
        await _load();
        return;
      }
      setState(() {
        _appointments = page.items;
        _total = page.total;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = userFacingErrorMessage(e);
        _loading = false;
      });
    }
  }

  void _refresh() {
    setState(() => _calendarRefresh++);
    _load();
  }

  void _selectDay(DateTime day) {
    final start = AppTimezone.dateTime(day.year, day.month, day.day);
    setState(() {
      _fromDate = start;
      _toDate = AppTimezone.endOfDay(start);
      _filterGeneration++;
    });
    _load(reset: true);
  }

  bool get _singleDay =>
      _fromDate.year == _toDate.year &&
      _fromDate.month == _toDate.month &&
      _fromDate.day == _toDate.day;

  void _onAction(Appointment a, AppointmentAction action) {
    if (_busyId != null) return;
    switch (action) {
      case AppointmentAction.sendForVitals:
        _sendForVitals(a);
      case AppointmentAction.sendForEncounter:
        _sendForEncounter(a);
      case AppointmentAction.openEncounter:
        _openEncounter(a, a.visitEncounterId!);
    }
  }

  Future<void> _showProblem(String message) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cannot send patient'),
        content: SizedBox(width: 380, child: Text(message)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendForVitals(Appointment a) async {
    setState(() => _busyId = a.id);
    String? problem;
    try {
      await _appointmentService.sendForVitals(a.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${a.patientDisplayName} was sent to the nurses for vitals.',
          ),
        ),
      );
      setState(() => _calendarRefresh++);
    } catch (e) {
      problem = userFacingErrorMessage(e);
    }
    if (!mounted) return;
    setState(() => _busyId = null);
    _load(silent: true);
    if (problem != null) await _showProblem(problem);
  }

  Future<void> _sendForEncounter(Appointment a) async {
    final doctorId = _staffId;
    if (doctorId.isEmpty) {
      await _showProblem('Please log in to start an encounter.');
      return;
    }
    setState(() => _busyId = a.id);
    ConsultationServiceLine? credit;
    try {
      final invoices = await _invoiceService.fetchPaidWithoutEncounter(
        patientId: a.patientId,
      );
      if (invoices.isNotEmpty) {
        final match = invoices.where((i) => i.id == a.queueInvoiceId);
        credit = (match.isNotEmpty ? match.first : invoices.first)
            .primaryConsultationCredit;
      }
    } catch (_) {
      // The backend still checks credit when the encounter starts.
    }
    if (!mounted) return;
    setState(() => _busyId = null);

    String? problem;
    final encounterId = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StartEncounterDialog(
        patientName: a.patientDisplayName,
        consultationCredit: credit,
        onOpen: () async {
          try {
            final encounter = await _encounterService.startOutpatient(
              patientId: a.patientId,
              doctorId: doctorId,
              appointmentId: a.id,
            );
            if (ctx.mounted) Navigator.of(ctx).pop(encounter.id);
          } catch (e) {
            problem = e is OutpatientStartException
                ? mapOutpatientStartError(e.message)
                : userFacingErrorMessage(e);
            if (ctx.mounted) Navigator.of(ctx).pop();
          }
        },
      ),
    );
    if (!mounted) return;
    if (encounterId != null) {
      setState(() => _calendarRefresh++);
      await _openEncounter(a, encounterId);
    } else if (problem != null) {
      _load(silent: true);
      await _showProblem(problem!);
    }
  }

  String? _vitalsJson(Appointment a) {
    final raw = a.vitals;
    if (raw == null) return null;
    try {
      return jsonEncode(PatientVitalsModel.fromJson(raw).toJson());
    } catch (_) {
      return null;
    }
  }

  Future<void> _openEncounter(Appointment a, String encounterId) async {
    final PageRouteInfo route =
        AppointmentStage.of(a) == AppointmentStage.completed
        ? DoctorCompletedEncounterViewRoute(
            encounterId: encounterId,
            patientId: a.patientId,
          )
        : DoctorEncounterViewRoute(
            encounterId: encounterId,
            patientId: a.patientId,
            patientVitalsJson: _vitalsJson(a),
          );
    await context.router.push(route);
    if (mounted) _load(silent: true);
  }

  Widget _calendar() => AppointmentsCalendarCard(
    appointmentService: _appointmentService,
    staffId: _doctorFilter,
    includeUnassigned: true,
    openSheetOnSelect: false,
    onDaySelected: _selectDay,
    selectedDay: DateTime(_fromDate.year, _fromDate.month, _fromDate.day),
    refreshToken: _calendarRefresh,
  );

  void _openCalendarSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: AppointmentsCalendarCard(
            appointmentService: _appointmentService,
            staffId: _doctorFilter,
            includeUnassigned: true,
            openSheetOnSelect: false,
            selectedDay: DateTime(
              _fromDate.year,
              _fromDate.month,
              _fromDate.day,
            ),
            onDaySelected: (day) {
              Navigator.of(ctx).pop();
              _selectDay(day);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return ResponsiveBody(
      center: false,
      builder: (context, bp) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1100;
          final controls = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_hasPersonalList)
                FilterChip(
                  label: const Text('Show all'),
                  selected: _showAll,
                  onSelected: (v) {
                    setState(() => _showAll = v);
                    _load(reset: true);
                  },
                ),
              if (!wide)
                IconButton(
                  tooltip: 'Calendar',
                  onPressed: _openCalendarSheet,
                  icon: const HeltySolidIcon(
                    icon: Icons.calendar_month_outlined,
                    color: Color(0xFF2563EB),
                  ),
                ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _refresh,
                icon: const HeltySolidIcon(
                  icon: Icons.refresh,
                  color: Color(0xFF0D9488),
                ),
              ),
            ],
          );
          final title = Row(
            children: [
              const HeltySolidIcon(
                icon: Icons.event_available_outlined,
                color: Color(0xFF7C3AED),
                size: 34,
                iconSize: 18,
                radius: AppTheme.radiusMd,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Appointments',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    HeltyEllipsisText(
                      text: _showAll
                          ? 'Showing all appointments.'
                          : 'Showing your appointments and unassigned ones.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeltyEntrance(
                child: bp.isMobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [title, const SizedBox(height: 8), controls],
                      )
                    : Row(
                        children: [
                          Expanded(child: title),
                          controls,
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              FromToDateFilter(
                key: ValueKey(_filterGeneration),
                doRefresh: () => setState(() => _calendarRefresh++),
                dateFilter: true,
                colorful: true,
                initialFrom: _fromDate,
                initialTo: _toDate,
                notifyOnInit: false,
                onFilterChanged: (_, _, from, to) {
                  setState(() {
                    _fromDate = from ?? AppTimezone.startOfDay();
                    _toDate = to ?? AppTimezone.endOfDay();
                  });
                  _load(reset: true);
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _listCard(context)),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 330,
                            child: SingleChildScrollView(child: _calendar()),
                          ),
                        ],
                      )
                    : _listCard(context),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _listCard(BuildContext context) {
    return HeltySurfaceCard(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _listBody(context)),
            if (!_loading && _error == null && _appointments.isNotEmpty)
              _footer(context),
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text, {Widget? action, Color? color}) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: color ?? cs.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: color ?? cs.onSurfaceVariant),
            ),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      ),
    );
  }

  Widget _listBody(BuildContext context) {
    if (_loading) return const HeltySkeleton.list();
    if (_error != null) {
      return _message(
        Icons.error_outline,
        _error!,
        color: Theme.of(context).colorScheme.error,
        action: FilledButton(onPressed: _load, child: const Text('Retry')),
      );
    }
    if (_appointments.isEmpty) {
      return _message(
        Icons.event_busy_outlined,
        _singleDay
            ? 'No appointments on this day.'
            : 'No appointments in this date range.',
        action: _showAll
            ? null
            : TextButton(
                onPressed: () {
                  setState(() => _showAll = true);
                  _load(reset: true);
                },
                child: const Text('Show all appointments'),
              ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final rows = ListView.separated(
          itemCount: _appointments.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final a = _appointments[i];
            return AppointmentVisitRow(
              key: ValueKey(a.id),
              appointment: a,
              compact: compact,
              zebra: i.isOdd,
              showDate: !_singleDay,
              busy: _busyId == a.id,
              onAction: (action) => _onAction(a, action),
            );
          },
        );
        if (compact) return rows;
        return ResponsiveDataTable(
          minWidth: 900,
          child: Column(
            children: [
              const AppointmentTableHeader(),
              const Divider(height: 1),
              Expanded(child: rows),
            ],
          ),
        );
      },
    );
  }

  Widget _footer(BuildContext context) {
    final end = _skip + _appointments.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_skip + 1}–$end of $_total',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              IconButton(
                tooltip: 'Previous page',
                onPressed: _skip > 0
                    ? () {
                        _skip = (_skip - _pageSize).clamp(0, _total);
                        _load();
                      }
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next page',
                onPressed: end < _total
                    ? () {
                        _skip += _pageSize;
                        _load();
                      }
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

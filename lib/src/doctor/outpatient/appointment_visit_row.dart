import 'package:flutter/material.dart';
import 'package:helty/src/helper/app_timezone.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/models/appointment_model.dart';
import 'package:helty/src/widgets/helty_surface.dart';

enum AppointmentStage {
  scheduled('Scheduled', Color(0xFF2563EB)),
  awaitingVitals('Awaiting vitals', Color(0xFFEA580C)),
  inRoom('In consulting room', Color(0xFF0D9488)),
  inConsultation('In consultation', Color(0xFF7C3AED)),
  completed('Completed', Color(0xFF16A34A)),
  noShow('No show', Color(0xFF64748B)),
  cancelled('Cancelled', Color(0xFFDC2626)),
  pending('Awaiting confirmation', Color(0xFF64748B));

  const AppointmentStage(this.label, this.color);
  final String label;
  final Color color;

  static AppointmentStage of(Appointment a) {
    switch (a.visitStage) {
      case 'SCHEDULED':
        return scheduled;
      case 'AWAITING_VITALS':
        return awaitingVitals;
      case 'IN_CONSULTING_ROOM':
        return inRoom;
      case 'IN_CONSULTATION':
        return inConsultation;
      case 'COMPLETED':
        return completed;
      case 'NO_SHOW':
        return noShow;
      case 'CANCELLED':
        return cancelled;
      case 'PENDING':
        return pending;
    }
    switch (a.status.trim().toLowerCase()) {
      case 'scheduled':
      case 'rescheduled':
      case 'confirmed':
        return scheduled;
      case 'completed':
        return completed;
      case 'no_show':
        return noShow;
      case 'cancelled':
        return cancelled;
      default:
        return pending;
    }
  }
}

enum AppointmentAction { sendForVitals, sendForEncounter, openEncounter }

List<AppointmentAction> appointmentActions(Appointment a, {DateTime? now}) {
  final stage = AppointmentStage.of(a);
  switch (stage) {
    case AppointmentStage.inConsultation:
    case AppointmentStage.completed:
      return a.visitEncounterId != null
          ? const [AppointmentAction.openEncounter]
          : const [];
    case AppointmentStage.scheduled:
    case AppointmentStage.awaitingVitals:
    case AppointmentStage.inRoom:
      if (a.appointmentDate.isAfter(AppTimezone.endOfDay(now))) {
        return const [];
      }
      return stage == AppointmentStage.scheduled
          ? const [
              AppointmentAction.sendForVitals,
              AppointmentAction.sendForEncounter,
            ]
          : const [AppointmentAction.sendForEncounter];
    default:
      return const [];
  }
}

String appointmentStageLabel(Appointment a) {
  final stage = AppointmentStage.of(a);
  final room = a.consultingRoomName;
  return stage == AppointmentStage.inRoom && room != null
      ? 'In $room'
      : stage.label;
}

String appointmentDoctorLabel(Appointment a) =>
    (a.staffId ?? '').isEmpty ? 'Unassigned' : a.doctorDisplayName;

const double _actionsWidth = 300;

Widget _cell(int flex, Widget child) => Expanded(
  flex: flex,
  child: Padding(padding: const EdgeInsets.only(right: 20), child: child),
);

class AppointmentTableHeader extends StatelessWidget {
  const AppointmentTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.bold,
      letterSpacing: 0.4,
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget h(String t) => Text(t, style: style, maxLines: 1);
    return Container(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.03),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _cell(3, h('PATIENT')),
          _cell(2, h('TIME')),
          _cell(2, h('DOCTOR')),
          _cell(2, h('STATUS')),
          SizedBox(width: _actionsWidth, child: h('ACTIONS')),
        ],
      ),
    );
  }
}

class AppointmentVisitRow extends StatelessWidget {
  const AppointmentVisitRow({
    super.key,
    required this.appointment,
    required this.onAction,
    this.compact = false,
    this.busy = false,
    this.zebra = false,
    this.showDate = false,
  });

  final Appointment appointment;
  final ValueChanged<AppointmentAction> onAction;
  final bool compact;
  final bool busy;
  final bool zebra;
  final bool showDate;

  Widget _actions() {
    final actions = appointmentActions(appointment);
    if (busy) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (actions.isEmpty) return const SizedBox.shrink();
    const density = VisualDensity.compact;
    const padding = EdgeInsets.symmetric(horizontal: 12);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, action) in actions.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          if (action == AppointmentAction.sendForEncounter)
            FilledButton(
              style: FilledButton.styleFrom(
                visualDensity: density,
                padding: padding,
              ),
              onPressed: () => onAction(action),
              child: const Text('Send for encounter'),
            )
          else
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                visualDensity: density,
                padding: padding,
              ),
              onPressed: () => onAction(action),
              child: Text(
                action == AppointmentAction.sendForVitals
                    ? 'Send for vitals'
                    : 'Open encounter',
              ),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final a = appointment;
    final stage = AppointmentStage.of(a);
    final time = showDate
        ? DateFormatter.dateTime(a.appointmentDate)
        : DateFormatter.timeOnly(a.appointmentDate);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: cs.onSurfaceVariant,
    );
    final name = HeltyEllipsisText(
      text: a.patientDisplayName,
      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    final detail = a.hospitalNumber ?? a.reason ?? a.notes;

    if (compact) {
      final hasActions = appointmentActions(a).isNotEmpty;
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            name,
            const SizedBox(height: 4),
            Text(
              [time, appointmentDoctorLabel(a), ?a.hospitalNumber].join(' • '),
              style: muted,
            ),
            const SizedBox(height: 8),
            HeltyStatusChip(
              label: appointmentStageLabel(a),
              color: stage.color,
            ),
            if (hasActions) ...[
              const SizedBox(height: 10),
              FittedBox(fit: BoxFit.scaleDown, child: _actions()),
            ],
          ],
        ),
      );
    }

    return Container(
      color: zebra ? cs.onSurface.withValues(alpha: 0.035) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          _cell(
            3,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                if (detail != null)
                  HeltyEllipsisText(text: detail, style: muted),
              ],
            ),
          ),
          _cell(2, HeltyEllipsisText(text: time)),
          _cell(2, HeltyEllipsisText(text: appointmentDoctorLabel(a))),
          _cell(
            2,
            HeltyEllipsisChip(
              label: appointmentStageLabel(a),
              color: stage.color,
            ),
          ),
          SizedBox(
            width: _actionsWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(fit: BoxFit.scaleDown, child: _actions()),
            ),
          ),
        ],
      ),
    );
  }
}

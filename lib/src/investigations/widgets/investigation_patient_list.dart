import 'package:flutter/material.dart';

import '../../core/extensions/number.extention.dart';
import '../../core/widgets/patient_avatar.dart';
import '../../helper/date.formatter.dart';
import '../../lab/ui/widgets/lab_clinical_ui.dart';
import '../../widgets/helty_surface.dart';
import '../models/investigation_models.dart';

class InvestigationPatientList extends StatelessWidget {
  const InvestigationPatientList({
    super.key,
    required this.groups,
    this.loading = false,
    this.skip = 0,
    this.pageSize = 20,
    this.total,
    this.hasMore = false,
    this.onPrev,
    this.onNext,
    this.trailing,
  });

  final List<InvestigationPatientGroup> groups;
  final bool loading;
  final int skip;
  final int pageSize;
  final int? total;
  final bool hasMore;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final footer = LabPaginationFooter(
      skip: skip,
      pageSize: pageSize,
      shown: groups.length,
      total: total ?? groups.length,
      hasMore: hasMore,
      onPrev: onPrev ?? () {},
      onNext: onNext ?? () {},
      noun: 'patients',
    );

    Widget titleBar() {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
        child: Row(
          children: [
            const HeltySolidIcon(
              icon: Icons.people_outline,
              color: LabClinicalUi.iconIndigo,
              size: 26,
              iconSize: 14,
              radius: 7,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Patients',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      );
    }

    if (loading) {
      return HeltySurfaceCard(
        child: Column(
          children: [
            titleBar(),
            const Expanded(child: Center(child: CircularProgressIndicator())),
            footer,
          ],
        ),
      );
    }

    if (groups.isEmpty) {
      return HeltySurfaceCard(
        child: Column(
          children: [
            titleBar(),
            Expanded(
              child: Center(
                child: Text(
                  'No patients in this range.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            footer,
          ],
        ),
      );
    }

    return HeltySurfaceCard(
      child: Column(
        children: [
          titleBar(),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              itemCount: groups.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                return _PatientExpansionTile(
                  group: groups[index],
                  index: skip + index + 1,
                );
              },
            ),
          ),
          footer,
        ],
      ),
    );
  }
}

class _PatientExpansionTile extends StatelessWidget {
  const _PatientExpansionTile({required this.group, required this.index});

  final InvestigationPatientGroup group;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = group.resolvedPatientName;
    final patientId = group.patient?.patientId;

    return Material(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(10),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '$index',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              PatientAvatar(
                avatarUrl: group.patient?.avatarUrl,
                firstName: group.patient?.firstName,
                surname: group.patient?.surname,
                displayName: name,
                size: 32,
              ),
            ],
          ),
          title: Text(
            name,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [
              if (patientId != null && patientId.isNotEmpty) patientId,
              '${group.testCount} test${group.testCount == 1 ? '' : 's'}',
              group.totalAmount.toFinancial(isMoney: true),
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            for (final test in group.tests) _TestLine(row: test),
          ],
        ),
      ),
    );
  }
}

class _TestLine extends StatelessWidget {
  const _TestLine({required this.row});

  final InvestigationListRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final ward = row.department?.name?.trim();
    final created = row.createdAt == null
        ? null
        : DateFormatter.dateTime(row.createdAt!);

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.testName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                row.amount.toFinancial(isMoney: true),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              row.status,
              if (ward != null && ward.isNotEmpty) ward,
              ?created,
            ].join(' · '),
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

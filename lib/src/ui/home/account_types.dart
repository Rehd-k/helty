import 'package:flutter/material.dart';

import '../../../app_router.gr.dart';
import '../../app/product_definition.dart';
import '../../app/product_environment.dart';
import '../../auth/department_head_permissions.dart';
import '../../auth/nursing_permissions.dart';
import '../../hospital_assets/ui/asset_theme.dart';
import '../../models/staff_model.dart';
import '../../nursing/models/nursing_models.dart';
import '../../reports/services/hospital_reports_service.dart';
import '../../shared/department_colors.dart';
import 'home_screen.dart';

bool get _isHospitalProduct =>
    ProductEnvironment.currentProduct == AppProduct.hospital;

/// Clinical unified patient lookup for clinical departments.
const patientHubMenuItem = MenuItem(
  label: 'Patient Hub',
  icon: Icons.hub_outlined,
  route: PatientHubSearchRoute(),
);

List<MenuItem> get frontDesk => [
  MenuItem(
    color: DepartmentColors.frontDesk,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: FrontDeskDashboardRoute(),
  ),
  if (_isHospitalProduct)
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'View Waiting Patients',
      icon: Icons.add_alarm_outlined,
      route: NewPatientRoute(use: 'For Register'),
    ),
  MenuItem(
    color: DepartmentColors.frontDesk,
    label: 'Add New Patient',
    icon: Icons.view_agenda_outlined,
    route: PatientFormRoute(),
  ),
  MenuItem(
    color: DepartmentColors.frontDesk,
    label: 'View Patients',
    icon: Icons.add_alarm_outlined,
    route: PatientListRoute(),
  ),
  MenuItem(
    color: DepartmentColors.frontDesk,
    label: 'Registered today',
    icon: Icons.today_outlined,
    route: TodayPatientsRoute(),
  ),
  if (_isHospitalProduct) ...[
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'Add New Appointment',
      icon: Icons.view_agenda_outlined,
      route: NewAppointmentRoute(),
    ),
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'View Appointments',
      icon: Icons.add_alarm_outlined,
      route: AppointmentListRoute(),
    ),
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'Patient devices',
      icon: Icons.phonelink_lock_outlined,
      route: PendingDeviceApprovalsRoute(),
    ),
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'App login codes',
      icon: Icons.pin_outlined,
      route: PatientLoginCodesRoute(),
    ),
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'Family links',
      icon: Icons.family_restroom,
      route: FamilyLinksRoute(),
    ),
    MenuItem(
      color: DepartmentColors.frontDesk,
      label: 'Link one-time patient',
      icon: Icons.link,
      route: LinkOneTimePatientRoute(),
    ),
  ],
];

/// Same entries as [frontDesk] plus completed encounters (medical records only).
List<MenuItem> get medicalRecordsMenu => [
  patientHubMenuItem,
  ...frontDesk,
  MenuItem(
    color: DepartmentColors.medicalRecords,
    label: 'Patient chart',
    icon: Icons.folder_shared_outlined,
    route: PatientChartSelectRoute(),
  ),
  MenuItem(
    color: DepartmentColors.medicalRecords,
    label: 'Completed Encounters',
    icon: Icons.check_circle_outline,
    route: DoctorCompletedEncountersRoute(),
  ),
  MenuItem(
    color: DepartmentColors.medicalRecords,
    label: 'Paid consultation report',
    icon: Icons.receipt_long_outlined,
    route: ConsultationPaymentReportRoute(),
  ),
  if (_isHospitalProduct) ...[
    MenuItem(
      color: DepartmentColors.medicalRecords,
      label: 'Appointment Requests',
      icon: Icons.event_available_outlined,
      route: AppointmentRequestsRoute(),
    ),
    MenuItem(
      color: DepartmentColors.medicalRecords,
      label: 'Hospital reports',
      icon: Icons.assessment_outlined,
      route: HospitalReportsHubRoute(),
    ),
    const MenuItem(
      color: DepartmentColors.medicalRecords,
      label: 'Health campaigns',
      icon: Icons.campaign_outlined,
      route: HealthCampaignsAdminRoute(),
    ),
    const MenuItem(
      color: DepartmentColors.medicalRecords,
      label: 'Health news',
      icon: Icons.newspaper_outlined,
      route: HealthNewsAdminRoute(),
    ),
  ],
];

List<MenuItem> get bills => [
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Dashboard',
    icon: Icons.dashboard_customize_outlined,
    route: BillingDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Pending Transaction',
    icon: Icons.pending_actions_outlined,
    route: PendingBillsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Patient billing account',
    icon: Icons.account_balance_wallet_outlined,
    route: EnlistPaitientRoute(serviceName: 'billing_account'),
  ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Render Service',
    icon: Icons.dataset_outlined,
    route: EnlistPaitientRoute(serviceName: 'OPD'),
  ),
  if (_isHospitalProduct) ...[
    MenuItem(
      color: DepartmentColors.billing,
      label: 'Process Ward Payment',
      icon: Icons.access_time_filled_outlined,
      route: EnlistPaitientRoute(serviceName: 'inpatient'),
    ),
    MenuItem(
      color: DepartmentColors.billing,
      label: 'Admitted Patients',
      icon: Icons.bed_outlined,
      route: BillingWardInpatientsRoute(),
    ),
    MenuItem(
      color: DepartmentColors.billing,
      label: 'Awaiting Billing Clearance',
      icon: Icons.fact_check_outlined,
      route: AwaitingBillingClearanceRoute(),
    ),
  ],
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Add Service',
    icon: Icons.add_box_outlined,
    route: SystemSetupRoute(),
  ),
  // MenuItem(
  //   label: 'Debt/Insurance Payment',
  //   icon: Icons.personal_injury_outlined,
  //   route: NotAvailableRoute(),
  // ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Transaction',
    icon: Icons.list_outlined,
    route: TransactionsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Credit',
    icon: Icons.account_balance_wallet_outlined,
    route: CreditDepositsRoute(),
  ),
  if (_isHospitalProduct)
    MenuItem(
      color: DepartmentColors.billing,
      label: 'Hospital reports',
      icon: Icons.assessment_outlined,
      route: HospitalReportsHubRoute(),
    ),
];

/// Extra entries for billing head only (reports + refund approvals).
final billingHeadExtraMenu = <MenuItem>[
  const MenuItem(
    color: DepartmentColors.billing,
    label: 'Item refund requests',
    icon: Icons.receipt_long_outlined,
    route: AccountsRefundRequestsRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.billing,
    label: 'Revenue by service',
    icon: Icons.category_rounded,
    route: AccountsRevenueByServiceRoute(),
  ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Hospital reports',
    icon: Icons.assessment_outlined,
    route: HospitalReportsHubRoute(),
  ),
];

/// HMO desk — same enlist → render-service workflow as billing (narrower than [bills]).
List<MenuItem> get hmoDeskMenu => [
  patientHubMenuItem,
  MenuItem(
    label: 'HMO plans',
    icon: Icons.health_and_safety_outlined,
    route: HmoListRoute(),
  ),
  MenuItem(
    label: 'Add HMO',
    icon: Icons.add_business_outlined,
    route: HmoFormRoute(),
  ),
  MenuItem(
    label: 'HMO service pricing',
    icon: Icons.price_change_outlined,
    route: HmoServicePricingRoute(),
  ),
  MenuItem(
    label: 'Pending Transaction',
    icon: Icons.pending_actions_outlined,
    route: PendingBillsRoute(),
  ),
  MenuItem(
    label: 'Patient billing account',
    icon: Icons.account_balance_wallet_outlined,
    route: EnlistPaitientRoute(serviceName: 'billing_account'),
  ),
  MenuItem(
    label: 'Render Service',
    icon: Icons.dataset_outlined,
    route: EnlistPaitientRoute(serviceName: 'OPD'),
  ),
  if (_isHospitalProduct)
    MenuItem(
      label: 'Process Ward Payment',
      icon: Icons.access_time_filled_outlined,
      route: EnlistPaitientRoute(serviceName: 'inpatient'),
    ),
  const MenuItem(
    label: 'Receivables',
    icon: Icons.receipt_long_outlined,
    route: ReceivablesHmoRoute(),
    children: [
      MenuItem(
        label: 'HMO Receivables',
        icon: Icons.health_and_safety_outlined,
        route: ReceivablesHmoRoute(),
      ),
      MenuItem(
        label: 'Discount Receivables',
        icon: Icons.sell_outlined,
        route: ReceivablesDiscountRoute(),
      ),
    ],
  ),
];

List<MenuItem> get nurses => [
  MenuItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: NursesDashboardRoute(),
  ),
  MenuItem(
    label: 'Shift roster',
    icon: Icons.calendar_month_outlined,
    route: NursingRosterRoute(),
  ),
  MenuItem(
    label: 'Patient assignments',
    icon: Icons.assignment_ind_outlined,
    route: NursingAssignmentsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.emergency,
    label: 'ED Board',
    icon: Icons.emergency_outlined,
    route: EdBoardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.emergency,
    label: 'Emergency Requests',
    icon: Icons.sos_outlined,
    route: EdEmergencyRequestsRoute(),
  ),
  patientHubMenuItem,
  MenuItem(
    label: 'Waiting Patients',
    icon: Icons.add_alarm_outlined,
    route: WaitingPatientsRoute(),
  ),
  MenuItem(
    label: 'Inpatients (Ward Census)',
    icon: Icons.bed,
    route: InpatientsListRoute(),
  ),
  MenuItem(
    label: 'Awaiting Nurses Clearance',
    icon: Icons.fact_check_outlined,
    route: AwaitingNursesClearanceRoute(),
  ),
  MenuItem(
    label: 'Consumables',
    icon: Icons.medical_information_outlined,
    route: EnlistPaitientRoute(serviceName: 'Consumables'),
  ),
  MenuItem(
    label: 'Hospital reports',
    icon: Icons.assessment_outlined,
    route: HospitalReportsHubRoute(),
  ),
  MenuItem(
    color: DepartmentColors.obgyn,
    label: 'O&G Dashboard',
    icon: Icons.pregnant_woman_rounded,
    route: ObstetricsDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.obgyn,
    label: 'Pregnancies (by patient)',
    icon: Icons.family_restroom_rounded,
    route: ObstetricsPatientSelectRoute(),
  ),
  MenuItem(
    color: DepartmentColors.obgyn,
    label: 'Gynaecology procedures',
    icon: Icons.medical_services_rounded,
    route: ObstetricsGynaeProceduresRoute(),
  ),
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'Radiology',
    icon: Icons.radar_rounded,
    route: RadiologyDashboardRoute(),
  ),
  if (_isHospitalProduct)
    MenuItem(
      label: 'Appointments',
      icon: Icons.calendar_month,
      route: AppointmentListRoute(),
      children: [
        MenuItem(
          label: 'Add New Appointment',
          icon: Icons.view_agenda_outlined,
          route: NewAppointmentRoute(),
        ),
        MenuItem(
          label: 'View Appointments',
          icon: Icons.add_alarm_outlined,
          route: AppointmentListRoute(),
        ),
      ],
    ),
];

/// Role-filtered nursing menu (see docs/nursing-roles-frontend-guide.md).
List<MenuItem> nurseMenuFor(Staff? staff, NursingDashboardMe? bootstrap) {
  if (!isNursingStaff(staff)) return const [];

  final matron = isMatron(staff);
  final charge = isChargeNurse(staff);
  final wardCharge = isWardIcuErChargeNurse(staff);
  final opdOngCharge = isOpdOngChargeNurse(staff);
  final erCharge = isEmergencyChargeNurse(staff);
  final ongCharge = isOngChargeNurse(staff);
  final inpatientLine = isInpatientLineNurse(staff);
  final outpatientLine = isOutpatientLineNurse(staff);
  final regularNurse = isRegularNurse(staff);

  final showWaiting = matron || opdOngCharge || outpatientLine || regularNurse;
  final showInpatients = matron || wardCharge || inpatientLine || regularNurse;
  final showEd = matron || erCharge || regularNurse;
  final showOng = matron || ongCharge || regularNurse;
  final showRoster = canManageShiftRoster(staff, bootstrap);
  final showAssignments = charge || matron;

  return nurses.where((item) {
    final route = item.route;
    if (route is NursesDashboardRoute) return true;
    if (route is NursingRosterRoute) return showRoster;
    if (route is NursingAssignmentsRoute) return showAssignments;
    if (route is EdBoardRoute) return showEd;
    if (route is EdEmergencyRequestsRoute) return showEd;
    if (route is WaitingPatientsRoute) return showWaiting;
    if (route is InpatientsListRoute) return showInpatients;
    if (route is AwaitingNursesClearanceRoute) return showInpatients;
    if (route is HospitalReportsHubRoute) return charge || matron;
    if (route is ObstetricsDashboardRoute ||
        route is ObstetricsPatientSelectRoute ||
        route is ObstetricsGynaeProceduresRoute) {
      return showOng;
    }
    return true;
  }).toList();
}

final doctors = <MenuItem>[
  MenuItem(
    label: 'My Appointments',
    icon: Icons.calendar_today_outlined,
    route: DoctorOutpatientListRoute(),
  ),
  MenuItem(
    label: 'Ongoing Encounters',
    icon: Icons.pending_actions_outlined,
    route: DoctorOngoingEncountersRoute(),
  ),
  patientHubMenuItem,
  MenuItem(
    label: 'Walk-in Queue',
    icon: Icons.people_outline,
    route: DoctorWalkInQueueRoute(),
  ),
  MenuItem(
    label: 'Waiting Patients',
    icon: Icons.hourglass_empty_outlined,
    route: DoctorWaitingPatientsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.emergency,
    label: 'ED Board',
    icon: Icons.emergency_outlined,
    route: EdBoardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.emergency,
    label: 'Emergency Requests',
    icon: Icons.sos_outlined,
    route: EdEmergencyRequestsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.emergency,
    label: 'ED Registration',
    icon: Icons.person_add_alt_1_outlined,
    route: EdRegistrationRoute(),
  ),
  MenuItem(
    label: 'Ward Rounds',
    icon: Icons.medical_services_outlined,
    route: WardRoundsRoute(),
  ),
  MenuItem(label: 'Inpatients', icon: Icons.bed, route: InpatientsListRoute()),
  MenuItem(
    label: 'Awaiting Nurses Clearance',
    icon: Icons.fact_check_outlined,
    route: AwaitingNursesClearanceRoute(),
  ),
  MenuItem(
    label: 'Consumables',
    icon: Icons.medical_information_outlined,
    route: EnlistPaitientRoute(serviceName: 'Consumables'),
  ),
  MenuItem(
    color: DepartmentColors.obgyn,
    label: 'O&G Dashboard',
    icon: Icons.pregnant_woman_rounded,
    route: ObstetricsDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.obgyn,
    label: 'Pregnancies (by patient)',
    icon: Icons.family_restroom_rounded,
    route: ObstetricsPatientSelectRoute(),
  ),
  MenuItem(
    color: DepartmentColors.obgyn,
    label: 'Gynaecology procedures',
    icon: Icons.medical_services_rounded,
    route: ObstetricsGynaeProceduresRoute(),
  ),

  MenuItem(
    label: 'Completed Encounters',
    icon: Icons.check_circle_outline,
    route: DoctorCompletedEncountersRoute(),
  ),
  MenuItem(
    label: 'Templates',
    icon: Icons.description_outlined,
    route: DoctorTemplatesRoute(),
  ),
  MenuItem(
    label: 'Profile',
    icon: Icons.person_outline,
    route: DoctorProfileRoute(),
  ),
];

/// Head-of-pharmacy only entries (command dashboard + financial reports).
final pharmacyHeadExtraMenu = <MenuItem>[
  const MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Head Dashboard',
    icon: Icons.space_dashboard_outlined,
    route: PharmacyHeadDashboardRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Pharmacy Reports',
    icon: Icons.assessment_outlined,
    route: PharmacyReportsHubRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Sales Breakdown',
    icon: Icons.pie_chart_outline,
    route: PharmacySalesBreakdownRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Inventory Valuation',
    icon: Icons.warehouse_outlined,
    route: PharmacyInventoryValuationRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Ward requests report',
    icon: Icons.account_tree_outlined,
    route: HospitalReportRoute(
      kind: HospitalReportKind.requestsByWard,
      initialRequestType: 'pharmacy',
    ),
  ),
];

final pharmacy = <MenuItem>[
  patientHubMenuItem,
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: PharmacyDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Medicine Inventory',
    icon: Icons.inventory_2_outlined,
    route: MedicineInventoryRoute(),
  ),

  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Add Supplier',
    icon: Icons.person_add_alt_1_outlined,
    route: AddSupplierRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Add Supply',
    icon: Icons.add_box_outlined,
    route: AddBatchRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Dispense History',
    icon: Icons.receipt_long_outlined,
    route: DispenseHistoryRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Stock Transfer',
    icon: Icons.move_to_inbox_outlined,
    route: StockTransferRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Create Requisition',
    icon: Icons.receipt_long_outlined,
    route: CreateRequisitionRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Supply History',
    icon: Icons.list_alt_outlined,
    route: SupplyHistoryRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Pharmacy Locations',
    icon: Icons.location_on_outlined,
    route: PharmacyLocationRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Medicine Sales',
    icon: Icons.add_alarm_outlined,
    route: EnlistPaitientRoute(serviceName: 'Pharmacy'),
  ),

  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Medication Requests',
    icon: Icons.medication_outlined,
    route: MedicationRequestsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Refill Requests',
    icon: Icons.autorenew_outlined,
    route: PharmacyRefillRequestsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Pharmacy Waiting Patient',
    icon: Icons.add_alarm_outlined,
    route: WaitingPatientRoute(),
  ),
];

final phamDispense = <MenuItem>[
  patientHubMenuItem,
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: PharmacyDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Medicine Inventory',
    icon: Icons.inventory_2_outlined,
    route: MedicineInventoryRoute(),
  ),

  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Add Supplier',
    icon: Icons.person_add_alt_1_outlined,
    route: AddSupplierRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Add Supply',
    icon: Icons.add_box_outlined,
    route: AddBatchRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Dispense History',
    icon: Icons.receipt_long_outlined,
    route: DispenseHistoryRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Stock Transfer',
    icon: Icons.move_to_inbox_outlined,
    route: StockTransferRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Create Requisition',
    icon: Icons.receipt_long_outlined,
    route: CreateRequisitionRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Supply History',
    icon: Icons.list_alt_outlined,
    route: SupplyHistoryRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Pharmacy Locations',
    icon: Icons.location_on_outlined,
    route: PharmacyLocationRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Medicine Sales',
    icon: Icons.add_alarm_outlined,
    route: EnlistPaitientRoute(serviceName: 'Pharmacy'),
  ),

  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Medication Requests',
    icon: Icons.medication_outlined,
    route: MedicationRequestsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Refill Requests',
    icon: Icons.autorenew_outlined,
    route: PharmacyRefillRequestsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Pharmacy Waiting Patient',
    icon: Icons.add_alarm_outlined,
    route: WaitingPatientRoute(),
  ),
];

final purchasesMenu = <MenuItem>[
  MenuItem(
    label: 'Inventory',
    icon: Icons.inventory_2_outlined,
    route: PurchasesInventoryRoute(),
  ),
  MenuItem(
    label: 'Add Supplier',
    icon: Icons.person_add_alt_1_outlined,
    route: PurchasesAddSupplierRoute(),
  ),
  MenuItem(
    label: 'Add Purchases',
    icon: Icons.add_box_outlined,
    route: PurchasesAddPurchaseRoute(),
  ),
  MenuItem(
    label: 'Stock Transfer',
    icon: Icons.move_to_inbox_outlined,
    route: PurchasesStockTransferRoute(),
  ),
  MenuItem(
    label: 'Transfer History',
    icon: Icons.receipt_long_outlined,
    route: PurchasesTransferHistoryRoute(),
  ),
  MenuItem(
    label: 'Purchase History',
    icon: Icons.list_alt_outlined,
    route: PurchasesPurchaseHistoryRoute(),
  ),
  MenuItem(
    label: 'Stores',
    icon: Icons.location_on_outlined,
    route: PurchasesLocationRoute(),
  ),
  MenuItem(
    label: 'Requisition History',
    icon: Icons.history_outlined,
    route: PurchasesRequisitionHistoryRoute(),
  ),
  MenuItem(
    label: 'Usage History',
    icon: Icons.history_toggle_off_outlined,
    route: PurchasesUsageHistoryRoute(),
  ),
  MenuItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: PurchasesDashboardRoute(),
  ),
];

final obstetrics = <MenuItem>[];

final labMenu = <MenuItem>[
  patientHubMenuItem,
  MenuItem(
    color: DepartmentColors.laboratory,
    label: 'Laboratory',
    icon: Icons.biotech_rounded,
    route: LabDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.laboratory,
    label: 'Investigations report',
    icon: Icons.assessment_outlined,
    route: LabInvestigationsRoute(),
  ),

  MenuItem(
    color: DepartmentColors.laboratory,
    label: 'New patient',
    icon: Icons.add_circle_outline_rounded,
    route: EnlistPaitientRoute(serviceName: 'lab'),
  ),
  MenuItem(
    color: DepartmentColors.laboratory,
    label: 'Waiting Patients',
    icon: Icons.receipt_long_outlined,
    route: NewPatientRoute(
      use: 'Laboratory',
      categoryQueries: const ['Laboratory', 'Laboratory Tests'],
    ),
  ),
  MenuItem(
    color: DepartmentColors.laboratory,
    label: 'Ward requests report',
    icon: Icons.assessment_outlined,
    route: HospitalReportRoute(
      kind: HospitalReportKind.requestsByWard,
      initialRequestType: 'lab',
    ),
  ),
];

final theatreMenu = <MenuItem>[
  patientHubMenuItem,
  MenuItem(
    color: DepartmentColors.theatre,
    label: 'Theatre',
    icon: Icons.medical_services_outlined,
    route: TheatreDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.theatre,
    label: 'Theatre rooms',
    icon: Icons.meeting_room_outlined,
    route: TheatreRoomsRoute(),
  ),
];

final dialysisMenu = <MenuItem>[
  patientHubMenuItem,
  MenuItem(
    label: 'Dialysis',
    icon: Icons.bloodtype_rounded,
    route: DialysisDashboardRoute(),
  ),
  MenuItem(
    label: 'New patient',
    icon: Icons.add_circle_outline_rounded,
    route: EnlistPaitientRoute(serviceName: 'dialysis'),
  ),
  MenuItem(
    label: 'Select patient',
    icon: Icons.person_search_outlined,
    route: DialysisSelectPatientRoute(),
  ),
  MenuItem(
    label: 'Consumables',
    icon: Icons.inventory_2_outlined,
    route: EnlistPaitientRoute(serviceName: 'Consumables'),
  ),
  MenuItem(
    label: 'Waiting Patients',
    icon: Icons.receipt_long_outlined,
    route: NewPatientRoute(
      use: 'Dialysis',
      categoryQueries: const ['Dialysis', 'Dialysis Services'],
    ),
  ),
];

final radiologyMenu = <MenuItem>[
  patientHubMenuItem,
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'Radiology',
    icon: Icons.radar_rounded,
    route: RadiologyDashboardRoute(),
  ),
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'Investigations report',
    icon: Icons.assessment_outlined,
    route: RadiologyInvestigationsRoute(),
  ),
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'Worklist',
    icon: Icons.list_alt_rounded,
    route: RadiologyWorklistRoute(),
  ),
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'New patient',
    icon: Icons.add_circle_outline_rounded,
    route: EnlistPaitientRoute(serviceName: 'Radiology'),
  ),
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'Waiting Patients',
    icon: Icons.receipt_long_outlined,
    route: NewPatientRoute(
      use: 'Radiology',
      categoryQueries: const ['Radiology & Imaging'],
    ),
  ),
  MenuItem(
    color: DepartmentColors.radiology,
    label: 'Ward requests report',
    icon: Icons.assessment_outlined,
    route: HospitalReportRoute(
      kind: HospitalReportKind.requestsByWard,
      initialRequestType: 'radiology',
    ),
  ),
];

/// Shared receivables subtree for accounting roles.
final _accountsReceivablesMenu = <MenuItem>[
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'HMO Receivables',
    icon: Icons.health_and_safety_outlined,
    route: ReceivablesHmoRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Discount Receivables',
    icon: Icons.sell_outlined,
    route: ReceivablesDiscountRoute(),
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Receivables analytics',
    icon: Icons.analytics_outlined,
    route: ReceivablesAnalyticsRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'AR aging report',
    icon: Icons.hourglass_bottom_rounded,
    route: AccountsAgingReportRoute(),
  ),
];

/// ACCOUNT_HEAD — full Accounts & Audit module.
final accountsHeadMenu = <MenuItem>[
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: AccountsDashboardRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Revenue analytics',
    icon: Icons.bar_chart_rounded,
    route: BillingDashboardRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Collections ledger',
    icon: Icons.list_alt_rounded,
    route: TransactionsRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Daily collections',
    icon: Icons.calendar_today_rounded,
    route: AccountsDailyCollectionsRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Consultation report',
    icon: Icons.receipt_long_outlined,
    route: ConsultationPaymentReportRoute(),
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Receivables',
    icon: Icons.receipt_long_outlined,
    route: ReceivablesHmoRoute(),
    children: _accountsReceivablesMenu,
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Cash & banking',
    icon: Icons.account_balance_outlined,
    route: AccountsBanksRoute(),
    children: [
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Bank accounts',
        icon: Icons.account_balance_outlined,
        route: AccountsBanksRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Patient wallets',
        icon: Icons.wallet_rounded,
        route: AccountsWalletsOverviewRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Daily cash recon',
        icon: Icons.calculate_rounded,
        route: AccountsDailyCashReconRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Bank reconciliation',
        icon: Icons.compare_arrows_rounded,
        route: AccountsBankReconRoute(),
      ),
    ],
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Financial reports',
    icon: Icons.assessment_rounded,
    route: AccountsFinancialReportsHubRoute(),
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Audit & compliance',
    icon: Icons.policy_rounded,
    route: AccountsAuditLogRoute(),
    children: [
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Audit log',
        icon: Icons.history_rounded,
        route: AccountsAuditLogRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Compliance checklist',
        icon: Icons.verified_user_outlined,
        route: AccountsComplianceRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Invoice changes',
        icon: Icons.edit_note_rounded,
        route: AccountsInvoiceChangesRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Refund history',
        icon: Icons.undo_rounded,
        route: AccountsRefundHistoryRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Leak detection',
        icon: Icons.shield_outlined,
        route: AccountsLeakDetectionRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Staff activity',
        icon: Icons.people_outline_rounded,
        route: AccountsStaffActivityRoute(),
      ),
    ],
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Approvals & GL',
    icon: Icons.fact_check_outlined,
    route: AccountsApprovalsRoute(),
    children: [
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Pending approvals',
        icon: Icons.fact_check_outlined,
        route: AccountsApprovalsRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Item refund requests',
        icon: Icons.receipt_long_outlined,
        route: AccountsRefundRequestsRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Period close',
        icon: Icons.lock_clock_rounded,
        route: AccountsPeriodCloseRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Journal entries',
        icon: Icons.menu_book_rounded,
        route: AccountsJournalEntriesRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Chart of accounts',
        icon: Icons.account_tree_rounded,
        route: AccountsChartOfAccountsRoute(),
      ),
    ],
  ),
];

/// ACCOUNTING_STAFF — operational finance (no approvals, GL, or head-only reports).
final accountsStaffMenu = <MenuItem>[
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: AccountsDashboardRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Revenue summary',
    icon: Icons.insights_outlined,
    route: AccountsRevenueSummaryRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Collections ledger',
    icon: Icons.list_alt_rounded,
    route: TransactionsRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Daily collections',
    icon: Icons.calendar_today_rounded,
    route: AccountsDailyCollectionsRoute(),
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Consultation report',
    icon: Icons.receipt_long_outlined,
    route: ConsultationPaymentReportRoute(),
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Receivables',
    icon: Icons.receipt_long_outlined,
    route: ReceivablesHmoRoute(),
    children: _accountsReceivablesMenu,
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Cash & banking',
    icon: Icons.account_balance_outlined,
    route: AccountsBanksRoute(),
    children: [
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Bank accounts (view)',
        icon: Icons.account_balance_outlined,
        route: AccountsBanksRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Patient wallets',
        icon: Icons.wallet_rounded,
        route: AccountsWalletsOverviewRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Daily cash recon',
        icon: Icons.calculate_rounded,
        route: AccountsDailyCashReconRoute(),
      ),
    ],
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Financial reports',
    icon: Icons.assessment_rounded,
    route: AccountsFinancialReportsHubRoute(),
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Audit (read-only)',
    icon: Icons.policy_rounded,
    route: AccountsAuditLogRoute(),
    children: [
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Audit log',
        icon: Icons.history_rounded,
        route: AccountsAuditLogRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Compliance checklist',
        icon: Icons.verified_user_outlined,
        route: AccountsComplianceRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Invoice changes',
        icon: Icons.edit_note_rounded,
        route: AccountsInvoiceChangesRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Refund history',
        icon: Icons.undo_rounded,
        route: AccountsRefundHistoryRoute(),
      ),
    ],
  ),
];

final storeMenu = <MenuItem>[
  MenuItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: StoreDashboardRoute(),
  ),
  MenuItem(
    label: 'Categories',
    icon: Icons.category_outlined,
    route: StoreCategoriesRoute(),
  ),
  MenuItem(
    label: 'Items',
    icon: Icons.inventory_2_outlined,
    route: StoreItemsRoute(),
  ),
  MenuItem(
    label: 'Locations',
    icon: Icons.location_on_outlined,
    route: StoreLocationsRoute(),
  ),
  MenuItem(
    label: 'Stock',
    icon: Icons.inventory_2_outlined,
    route: StoreStockRoute(),
  ),
  MenuItem(
    label: 'Movements',
    icon: Icons.move_to_inbox_outlined,
    route: StoreMovementsRoute(),
  ),
  MenuItem(
    label: 'Analytics',
    icon: Icons.analytics_outlined,
    route: StoreAnalyticsRoute(),
  ),
  MenuItem(
    label: 'Consumables catalog',
    icon: Icons.medical_services_outlined,
    route: StoreConsumablesCatalogRoute(),
  ),
  MenuItem(
    label: 'Consumable analytics',
    icon: Icons.insights_outlined,
    route: StoreConsumableAnalyticsRoute(),
  ),
];

/// Read-only desk for the audit department. Mutations stay with finance and CMD.
final auditDepartmentMenu = <MenuItem>[
  MenuItem(
    label: 'Staff activity',
    icon: Icons.fact_check_outlined,
    route: SuperAdminAuditLogRoute(),
    color: DepartmentColors.administration,
  ),
  MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Finance audit',
    icon: Icons.policy_rounded,
    route: AccountsAuditLogRoute(),
    children: [
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Audit log',
        icon: Icons.history_rounded,
        route: AccountsAuditLogRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Compliance checklist',
        icon: Icons.verified_user_outlined,
        route: AccountsComplianceRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Invoice changes',
        icon: Icons.edit_note_rounded,
        route: AccountsInvoiceChangesRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Refund history',
        icon: Icons.undo_rounded,
        route: AccountsRefundHistoryRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Leak detection',
        icon: Icons.shield_outlined,
        route: AccountsLeakDetectionRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.accountingFinance,
        label: 'Finance staff activity',
        icon: Icons.people_outline_rounded,
        route: AccountsStaffActivityRoute(),
      ),
    ],
  ),
  const MenuItem(
    color: DepartmentColors.accountingFinance,
    label: 'Financial reports',
    icon: Icons.assessment_rounded,
    route: AccountsFinancialReportsHubRoute(),
  ),
  MenuItem(
    label: 'Hospital reports',
    icon: Icons.assessment_outlined,
    route: HospitalReportsHubRoute(),
    color: DepartmentColors.administration,
  ),
  const MenuItem(
    label: 'Audit & compliance',
    icon: Icons.fact_check_outlined,
    route: CMDAuditComplianceRoute(),
    color: DepartmentColors.administration,
  ),
  MenuItem(
    color: DepartmentColors.pharmacy,
    label: 'Pharmacy stock',
    icon: Icons.medication_outlined,
    route: MedicineInventoryRoute(),
    children: [
      MenuItem(
        color: DepartmentColors.pharmacy,
        label: 'Medicine inventory',
        icon: Icons.inventory_2_outlined,
        route: MedicineInventoryRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.pharmacy,
        label: 'Pharmacy dashboard',
        icon: Icons.dashboard_outlined,
        route: PharmacyDashboardRoute(),
      ),
      MenuItem(
        color: DepartmentColors.pharmacy,
        label: 'Dispense history',
        icon: Icons.receipt_long_outlined,
        route: DispenseHistoryRoute(),
      ),
      MenuItem(
        color: DepartmentColors.pharmacy,
        label: 'Supply history',
        icon: Icons.list_alt_outlined,
        route: SupplyHistoryRoute(),
      ),
      const MenuItem(
        color: DepartmentColors.pharmacy,
        label: 'Pharmacy reports',
        icon: Icons.assessment_outlined,
        route: PharmacyReportsHubRoute(),
      ),
      MenuItem(
        color: DepartmentColors.pharmacy,
        label: 'Inventory valuation',
        icon: Icons.warehouse_outlined,
        route: PharmacyInventoryValuationRoute(),
      ),
    ],
  ),
  MenuItem(
    label: 'Store stock',
    icon: Icons.warehouse_outlined,
    route: StoreStockRoute(),
    children: [
      MenuItem(
        label: 'Stock on hand',
        icon: Icons.inventory_2_outlined,
        route: StoreStockRoute(),
      ),
      MenuItem(
        label: 'Store dashboard',
        icon: Icons.dashboard_outlined,
        route: StoreDashboardRoute(),
      ),
      MenuItem(
        label: 'Store items',
        icon: Icons.category_outlined,
        route: StoreItemsRoute(),
      ),
      MenuItem(
        label: 'Store analytics',
        icon: Icons.analytics_outlined,
        route: StoreAnalyticsRoute(),
      ),
      MenuItem(
        label: 'Consumable analytics',
        icon: Icons.insights_outlined,
        route: StoreConsumableAnalyticsRoute(),
      ),
    ],
  ),
  MenuItem(
    label: 'Purchases stock',
    icon: Icons.shopping_bag_outlined,
    route: PurchasesInventoryRoute(),
    children: [
      MenuItem(
        label: 'Purchases inventory',
        icon: Icons.inventory_2_outlined,
        route: PurchasesInventoryRoute(),
      ),
      MenuItem(
        label: 'Purchases dashboard',
        icon: Icons.dashboard_outlined,
        route: PurchasesDashboardRoute(),
      ),
      MenuItem(
        label: 'Purchase history',
        icon: Icons.list_alt_outlined,
        route: PurchasesPurchaseHistoryRoute(),
      ),
      MenuItem(
        label: 'Transfer history',
        icon: Icons.receipt_long_outlined,
        route: PurchasesTransferHistoryRoute(),
      ),
      MenuItem(
        label: 'Requisition history',
        icon: Icons.history_outlined,
        route: PurchasesRequisitionHistoryRoute(),
      ),
      MenuItem(
        label: 'Usage history',
        icon: Icons.history_toggle_off_outlined,
        route: PurchasesUsageHistoryRoute(),
      ),
    ],
  ),
  MenuItem(
    color: DepartmentColors.billing,
    label: 'Billing review',
    icon: Icons.receipt_long_outlined,
    route: BillingDashboardRoute(),
    children: [
      MenuItem(
        color: DepartmentColors.billing,
        label: 'Billing dashboard',
        icon: Icons.dashboard_customize_outlined,
        route: BillingDashboardRoute(),
      ),
      MenuItem(
        color: DepartmentColors.billing,
        label: 'Pending bills',
        icon: Icons.pending_actions_outlined,
        route: PendingBillsRoute(),
      ),
      MenuItem(
        color: DepartmentColors.billing,
        label: 'Transactions',
        icon: Icons.list_outlined,
        route: TransactionsRoute(),
      ),
      if (_isHospitalProduct)
        MenuItem(
          color: DepartmentColors.billing,
          label: 'Awaiting clearance',
          icon: Icons.fact_check_outlined,
          route: AwaitingBillingClearanceRoute(),
        ),
    ],
  ),
  MenuItem(
    label: 'Hospital stock',
    icon: Icons.inventory_2_outlined,
    route: const HospitalAssetsRoute(),
    color: DepartmentColors.administration,
  ),
];

final departmentHeadMenu = <MenuItem>[
  MenuItem(
    label: 'Department staff',
    icon: Icons.groups_outlined,
    route: DepartmentStaffRoute(),
    color: DepartmentColors.administration,
  ),
  MenuItem(
    label: 'Department shifts',
    icon: Icons.schedule_outlined,
    route: DepartmentRosterRoute(),
    color: DepartmentColors.administration,
  ),
];

MenuItem inventoryMenuItem(Staff? staff) {
  final wide = isHospitalWideInventoryViewer(staff);
  return MenuItem(
    label: wide ? 'Hospital inventory' : 'Department inventory',
    icon: Icons.inventory_2_outlined,
    route: const HospitalAssetsRoute(),
    color: wide
        ? DepartmentColors.administration
        : colorForAccountType(staff?.accountType?.apiValue ?? ''),
  );
}

final housekeepingMenu = <MenuItem>[
  MenuItem(
    label: 'Housekeeping',
    icon: Icons.cleaning_services_outlined,
    route: HousekeepingHomeRoute(),
    color: DepartmentColors.security,
  ),
  MenuItem(
    label: 'Workers',
    icon: Icons.people_outline,
    route: HousekeepingWorkersRoute(),
    color: DepartmentColors.security,
  ),
  MenuItem(
    label: 'Areas',
    icon: Icons.meeting_room_outlined,
    route: HousekeepingAreasRoute(),
    color: DepartmentColors.security,
  ),
  MenuItem(
    label: 'Shifts',
    icon: Icons.schedule_outlined,
    route: HousekeepingShiftsRoute(),
    color: DepartmentColors.security,
  ),
  MenuItem(
    label: 'Supplies',
    icon: Icons.inventory_outlined,
    route: HousekeepingSuppliesRoute(),
    color: DepartmentColors.security,
  ),
];

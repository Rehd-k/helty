import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../app_router.gr.dart';
import '../../helper/date.formatter.dart';
import '../../paitients/patient_model.dart';
import '../../paitients/patient_service.dart';
import '../../core/errors/user_facing_error.dart';
import '../../core/utils/patient_display_name.dart';
import '../../core/utils/search_request_gate.dart';
import '../../core/widgets/patient_avatar.dart';
import '../../widgets/filter.patients.dart';
import '../../widgets/empty.widget.dart';
import 'package:helty/src/core/responsive.dart';

@RoutePage()
class PatientChartSelectScreen extends StatefulWidget {
  const PatientChartSelectScreen({super.key});

  @override
  State<PatientChartSelectScreen> createState() =>
      _PatientChartSelectScreenState();
}

class _PatientChartSelectScreenState extends State<PatientChartSelectScreen> {
  final PatientService _patientService = PatientService();
  static const int _take = 20;

  String _query = '';
  String _filterCategory = 'patientId';
  DateTime? _fromDate;
  DateTime? _toDate;
  final String _sortBy = 'surname';
  final bool _isAscending = false;
  String? _error;
  final List<Patient> _patients = <Patient>[];
  bool _initialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _skip = 0;
  final SearchRequestGate _loadGate = SearchRequestGate();

  @override
  void initState() {
    super.initState();
    // First load comes from [PatientsFilterWidget] post-frame notify.
  }

  Future<void> _refreshPatients() async {
    final generation = _loadGate.next();
    setState(() {
      _skip = 0;
      _patients.clear();
      _hasMore = true;
      _initialLoading = true;
    });
    await _loadPatientsPage(reset: true, generation: generation);
  }

  Future<void> _loadPatientsPage({bool reset = false, int? generation}) async {
    if (!reset && (_isLoadingMore || !_hasMore)) return;
    if (!mounted) return;
    final gen = generation ?? _loadGate.generation;
    setState(() {
      if (!reset) _isLoadingMore = true;
    });
    try {
      final items = await _patientService.fetchPatients(
        query: _query.isEmpty ? null : _query,
        skip: _skip,
        take: _take,
        filterCategory: _filterCategory,
        fromDate: _fromDate,
        toDate: _toDate,
        sortBy: _sortBy,
        isAscending: _isAscending,
        listStatusFilter: PatientListStatusFilter.none,
      );
      if (!mounted || !_loadGate.isCurrent(gen)) return;
      setState(() {
        _patients.addAll(items);
        _skip += items.length;
        _hasMore = items.length == _take;
        _error = null;
      });
    } catch (e) {
      if (mounted && _loadGate.isCurrent(gen)) {
        setState(() => _error = userFacingErrorMessage(e));
      }
    } finally {
      if (mounted && _loadGate.isCurrent(gen)) {
        setState(() {
          _initialLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _openChart(Patient patient) {
    final uuid = patient.id;
    if (uuid == null || uuid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This patient has no system ID; cannot open chart.'),
        ),
      );
      return;
    }
    context.router.push(PatientChartRoute(patientUuid: uuid));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Patient chart')),
      body: ResponsiveBody(
        builder: (context, bp) => Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(bp.paddingH, 12, bp.paddingH, 0),
            child: PatientsFilterWidget(
              searchCategories: const [
                {'name': 'patientId', 'value': 'Patient ID'},
                {'name': 'cardNo', 'value': 'Card No'},
                {'name': 'fullName', 'value': 'Patient Name'},
              ],
              dateFilter: false,
              doRefresh: () {
                if (_initialLoading) return;
                _refreshPatients();
              },
              onFilterChanged: (query, category, from, to) async {
                setState(() {
                  _query = query;
                  _filterCategory = category;
                  _fromDate = from;
                  _toDate = to;
                });
                await _refreshPatients();
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(_error!, style: TextStyle(color: cs.error)),
            ),
          Expanded(
            child: _initialLoading
                ? const Center(child: CircularProgressIndicator())
                : _patients.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.person_search_outlined,
                        title: 'No patients found',
                        message: 'Adjust your search to locate a patient chart.',
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          if (_initialLoading) return;
                          await _refreshPatients();
                        },
                        child: ListView.builder(
                          itemCount: _patients.length + (_hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= _patients.length) {
                              if (_isLoadingMore) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              return Center(
                                child: TextButton(
                                  onPressed: () => _loadPatientsPage(),
                                  child: const Text('Load more'),
                                ),
                              );
                            }
                            final p = _patients[index];
                            return ListTile(
                              leading: PatientAvatar.fromPatient(p, size: 40),
                              title: Text(
                                displayedPersonName('${p.surname} ${p.firstName}'),
                              ),
                              subtitle: Text(
                                '${p.patientId} · ${DateFormatter.medicalDate(p.dob)}',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openChart(p),
                            );
                          },
                        ),
                      ),
          ),
        ],
        ),
      ),
    );
  }
}

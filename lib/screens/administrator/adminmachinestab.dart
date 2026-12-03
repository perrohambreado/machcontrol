import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import '../../models/reportmodel.dart';
import '../../models/machinemodel.dart';
import '../../services/reportservice.dart';
import '../../services/machineservice.dart';
import '../../widgets/reportdetailmodal.dart';

class AdminMachinesTab extends StatelessWidget {
  final AppUser user;

  const AdminMachinesTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Máquinas'),
      ),
      child: SafeArea(
        child: StreamBuilder<List<MachineModel>>(
          stream: MachineService().getAllMachinesStream(),
          builder: (context, machineSnapshot) {
            if (machineSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CupertinoActivityIndicator());
            }

            if (machineSnapshot.hasError) {
              return Center(
                child: Text('Error cargando máquinas: ${machineSnapshot.error}'),
              );
            }

            if (!machineSnapshot.hasData || machineSnapshot.data!.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.gear_alt,
                      size: 64,
                      color: CupertinoColors.systemGrey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No hay máquinas registradas',
                      style: TextStyle(
                        fontSize: 18,
                        color: CupertinoColors.systemGrey,
                      ),
                    ),
                  ],
                ),
              );
            }

            final machines = machineSnapshot.data!;
            return StreamBuilder<List<ReportModel>>(
              stream: ReportService().getAllReportsStream(),
              builder: (context, reportSnapshot) {
                if (reportSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CupertinoActivityIndicator());
                }

                final reports = reportSnapshot.data ?? [];
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: machines.length,
                  itemBuilder: (context, index) {
                    final machine = machines[index];
                    final machineReports = reports.where((report) =>
                    report.apoyoEnLinea == machine.name ||
                        report.apoyoEnLinea == machine.id
                    ).toList();

                    return _buildMachineCard(context, machine, machineReports);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildMachineCard(BuildContext context, MachineModel machine, List<ReportModel> machineReports) {
    final totalReports = machineReports.length;
    final openReports = machineReports.where((r) => r.status == ReportStatus.open).length;
    final inProgressReports = machineReports.where((r) => r.status == ReportStatus.inProgress).length;
    final completedReports = machineReports.where((r) => r.status == ReportStatus.completed).length;
    final criticalReports = machineReports.where((r) => r.maquinaDetenida && r.status != ReportStatus.completed).length;

    return GestureDetector(
      onTap: () => _showMachineReports(context, machine, machineReports),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),

        child: CupertinoListTile(
          backgroundColor: _getMachineCardColor(machine, criticalReports > 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          // El chip va junto al nombre, centrado en la misma línea, en vez de
          // pegado arriba a la derecha junto al contador.
          title: Row(
            children: [
              Flexible(
                child: Text(
                  machine.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
              if (criticalReports > 0) ...[
                const SizedBox(width: 8),
                _buildCriticalChip(),
              ],
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    machine.isActive ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.xmark_circle_fill,
                    size: 16,
                    color: machine.isActive ? CupertinoColors.systemGreen : CupertinoColors.systemRed,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    machine.isActive ? 'Activa' : 'Inactiva',
                    style: TextStyle(
                      fontSize: 12,
                      color: machine.isActive ? CupertinoColors.systemGreen : CupertinoColors.systemRed,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildReportCount('Total', totalReports, CupertinoColors.systemGrey),
                  const SizedBox(width: 16),
                  _buildReportCount('Abiertos', openReports, CupertinoColors.systemOrange),
                  const SizedBox(width: 16),
                  _buildReportCount('En Progreso', inProgressReports, CupertinoColors.activeBlue),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildReportCount('Completados', completedReports, CupertinoColors.systemGreen),
                  if (criticalReports > 0) ...[
                    const SizedBox(width: 10),
                    _buildReportCount('Críticos', criticalReports, CupertinoColors.systemRed),
                  ],
                ],
              ),
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                totalReports.toString(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: CupertinoColors.activeBlue,
                ),
              ),
              const Text(
                'reportes',
                style: TextStyle(
                  fontSize: 12,
                  color: CupertinoColors.systemGrey,
                ),
              ),
              const SizedBox(height: 16),
              const Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: CupertinoColors.systemGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCriticalChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: CupertinoColors.systemRed,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
            size: 11,
            color: CupertinoColors.white,
          ),
          SizedBox(width: 4),
          Text(
            'CRÍTICO',
            style: TextStyle(
              fontSize: 11,
              color: CupertinoColors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCount(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$label: $count',
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Color _getMachineCardColor(MachineModel machine, bool hasCriticalReports) {
    if (hasCriticalReports) {
      return CupertinoColors.systemRed.withValues(alpha: 0.1);
    } else if (!machine.isActive) {
      return CupertinoColors.systemGrey.withValues(alpha: 0.1);
    } else {
      return CupertinoColors.systemGrey6;
    }
  }

  void _showMachineReports(BuildContext context, MachineModel machine, List<ReportModel> machineReports) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => MachineReportsScreen(
          machine: machine,
          reports: machineReports,
        ),
      ),
    );
  }
}

class MachineReportsScreen extends StatefulWidget {
  final MachineModel machine;
  final List<ReportModel> reports;

  const MachineReportsScreen({
    super.key,
    required this.machine,
    required this.reports,
  });

  @override
  State<MachineReportsScreen> createState() => _MachineReportsScreenState();
}

class _MachineReportsScreenState extends State<MachineReportsScreen> {
  List<ReportModel> _filteredReports = [];
  String _selectedStatus = 'all';
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _filteredReports = List.from(widget.reports);
    _sortReports();
  }

  void _filterReports() {
    setState(() {
      _filteredReports = widget.reports.where((report) {
        final matchesStatus = _selectedStatus == 'all' ||
            (_selectedStatus == 'open' && report.status == ReportStatus.open) ||
            (_selectedStatus == 'inProgress' && report.status == ReportStatus.inProgress) ||
            (_selectedStatus == 'completed' && report.status == ReportStatus.completed);

        final matchesDate = _selectedDate == null ||
            (report.createdAt.year == _selectedDate!.year &&
                report.createdAt.month == _selectedDate!.month &&
                report.createdAt.day == _selectedDate!.day);

        return matchesStatus && matchesDate;
      }).toList();

      _sortReports();
    });
  }

  void _sortReports() {
    _filteredReports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Reportes - ${widget.machine.name}'),
        previousPageTitle: 'Máquinas',
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildFilters(),
            _buildMachineInfo(),
            Expanded(
              child: _buildReportsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: CupertinoColors.systemBackground,
        border: Border(
          bottom: BorderSide(color: CupertinoColors.systemGrey5),
        ),
      ),
      child: Column(
        children: [
          // Status filter
          Row(
            children: [
              const Text('Estado: '),
              const SizedBox(width: 8),
              Expanded(
                child: CupertinoSlidingSegmentedControl<String>(
                  children: const {
                    'all': Text('Todos'),
                    'open': Text('Abierto'),
                    'inProgress': Text('En Progreso'),
                    'completed': Text('Completado'),
                  },
                  onValueChanged: (value) {
                    setState(() => _selectedStatus = value!);
                    _filterReports();
                  },
                  groupValue: _selectedStatus,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Date filter and count
          Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _showDatePicker,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.calendar, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      _selectedDate == null
                          ? 'Filtrar por fecha'
                          : _formatDate(_selectedDate!),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (_selectedDate != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: const Text('Limpiar', style: TextStyle(fontSize: 14)),
                  onPressed: () {
                    setState(() => _selectedDate = null);
                    _filterReports();
                  },
                ),
              Text(
                '${_filteredReports.length} reportes',
                style: const TextStyle(
                  fontSize: 14,
                  color: CupertinoColors.systemGrey,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMachineInfo() {
    final criticalReports = _filteredReports.where((r) => r.maquinaDetenida && r.status != ReportStatus.completed).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: CupertinoColors.systemBackground,
        border: Border(
          bottom: BorderSide(color: CupertinoColors.systemGrey5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.machine.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(
                    widget.machine.isActive ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.xmark_circle_fill,
                    size: 16,
                    color: widget.machine.isActive ? CupertinoColors.systemGreen : CupertinoColors.systemRed,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.machine.isActive ? 'Activa' : 'Inactiva',
                    style: TextStyle(
                      fontSize: 12,
                      color: widget.machine.isActive ? CupertinoColors.systemGreen : CupertinoColors.systemRed,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (criticalReports > 0) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemRed,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '$criticalReports CRÍTICO${criticalReports > 1 ? 'S' : ''}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: CupertinoColors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList() {
    if (_filteredReports.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.doc_text,
              size: 64,
              color: CupertinoColors.systemGrey,
            ),
            SizedBox(height: 16),
            Text(
              'No hay reportes para mostrar',
              style: TextStyle(
                fontSize: 16,
                color: CupertinoColors.systemGrey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredReports.length,
      itemBuilder: (context, index) {
        final report = _filteredReports[index];
        return _buildReportCard(report);
      },
    );
  }

  Widget _buildReportCard(ReportModel report) {
    final hasAssignedTechnician = report.technicianId != null && report.technicianId!.isNotEmpty;

    return GestureDetector(
      onTap: () => _showReportDetails(report),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: CupertinoListTile(
          backgroundColor: _getReportCardColor(report),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),

          title: Text(
            report.identificadorUnico,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(report.tipoFalla.isEmpty ? 'Falla no especificada' : report.tipoFalla),
              const SizedBox(height: 4),
              if (report.comentarioFalla.isNotEmpty)
                Text(
                  report.comentarioFalla,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    report.maquinaDetenida
                        ? CupertinoIcons.stop_circle_fill
                        : CupertinoIcons.play_circle_fill,
                    size: 16,
                    color: report.maquinaDetenida
                        ? CupertinoColors.systemRed
                        : CupertinoColors.systemGreen,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    report.maquinaDetenida ? 'Máquina detenida' : 'Máquina funcionando',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Reportado: ${_formatDateTime(report.createdAt)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: CupertinoColors.secondaryLabel,
                ),
              ),
              if (hasAssignedTechnician) ...[
                const SizedBox(height: 2),
                Text(
                  'Técnico: ${report.atendio ?? 'Técnico'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CupertinoColors.activeBlue,
                  ),
                ),
              ],
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatusBadge(report.status),
              const SizedBox(height: 8),
              if (report.maquinaDetenida && report.status != ReportStatus.completed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemRed,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'CRÍTICO',
                    style: TextStyle(
                      fontSize: 8,
                      color: CupertinoColors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getReportCardColor(ReportModel report) {
    if (report.status == ReportStatus.completed) {
      return CupertinoColors.systemGreen.withValues(alpha: 0.1);
    } else if (report.maquinaDetenida && report.status != ReportStatus.completed) {
      return CupertinoColors.systemRed.withValues(alpha: 0.1);
    } else if (report.status == ReportStatus.inProgress) {
      return CupertinoColors.activeBlue.withValues(alpha: 0.1);
    } else {
      return CupertinoColors.systemGrey6;
    }
  }

  Widget _buildStatusBadge(ReportStatus status) {
    Color color;
    String text;

    switch (status) {
      case ReportStatus.open:
        color = CupertinoColors.systemOrange;
        text = 'Abierto';
        break;
      case ReportStatus.inProgress:
        color = CupertinoColors.activeBlue;
        text = 'En Progreso';
        break;
      case ReportStatus.completed:
        color = CupertinoColors.systemGreen;
        text = 'Completado';
        break;
      case ReportStatus.cancelled:
        color = CupertinoColors.systemRed;
        text = 'Cancelado';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  void _showDatePicker() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => Container(
        height: 200,
        color: CupertinoColors.systemBackground,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _selectedDate ?? DateTime.now(),
          onDateTimeChanged: (date) {
            setState(() => _selectedDate = date);
            _filterReports();
          },
        ),
      ),
    );
  }

  void _showReportDetails(ReportModel report) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => ReportDetailModal(report: report),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
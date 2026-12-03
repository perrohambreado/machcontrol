import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/models/reportmodel.dart';
import 'package:machcontrol/services/reportservice.dart';
import 'package:provider/provider.dart';

class AdminHomeTab extends StatefulWidget {
  final AppUser user;

  const AdminHomeTab({super.key, required this.user});

  @override
  State<AdminHomeTab> createState() => _AdminHomeTabState();
}

class _AdminHomeTabState extends State<AdminHomeTab> {
  final ReportService _reportService = ReportService();
  List<ReportModel> _allReports = [];
  final List<AppUser> _allUsers = [];
  Map<String, dynamic> _kpiData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      setState(() => _isLoading = true);

      // Load all reports
      final reports = await _reportService.getAllReports();

      // Get users from AuthService
      if (!mounted) return;
      final authService = Provider.of<AuthService>(context, listen: false);
      final users = await _getAllUsers(authService);

      // Calculate KPIs
      final kpis = _calculateKPIs(reports, users);

      setState(() {
        _allReports = reports;
        _kpiData = kpis;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog('Error cargando datos del dashboard: $e');
    }
  }

  Future<List<AppUser>> _getAllUsers(AuthService authService) async {
    try {
      // Implementación alternativa para obtener todos los usuarios
      // Esto debería hacerse en el AuthService realmente
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      return querySnapshot.docs
          .map((doc) => AppUser.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Error getting users: $e');
      return [authService.currentUser!]; // Al menos devolver el usuario actual
    }
  }

  Map<String, dynamic> _calculateKPIs(List<ReportModel> reports, List<AppUser> users) {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    // Active reports
    final activeReports = reports.where((r) => r.status == ReportStatus.open || r.status == ReportStatus.inProgress).length;

    // Average resolution time
    final completedReports = reports.where((r) => r.status == ReportStatus.completed && r.horaInicio != null && r.horaFinalizacion != null).toList();
    double avgResolutionTime = 0;
    if (completedReports.isNotEmpty) {
      final totalMinutes = completedReports.fold<int>(0, (total, report) {
        final duration = report.horaFinalizacion!.difference(report.horaInicio!);
        return total + duration.inMinutes;
      });
      avgResolutionTime = totalMinutes / completedReports.length;
    }

    // Most problematic machines
    final machineFailures = <String, int>{};
    for (final report in reports) {
      machineFailures[report.apoyoEnLinea] = (machineFailures[report.apoyoEnLinea] ?? 0) + 1;
    }
    final topMachine = machineFailures.entries.isNotEmpty
        ? machineFailures.entries.reduce((a, b) => a.value > b.value ? a : b)
        : null;

    // Most active technicians
    final technicianActivity = <String, int>{};
    for (final report in reports.where((r) => r.technicianId != null)) {
      technicianActivity[report.technicianId!] = (technicianActivity[report.technicianId!] ?? 0) + 1;
    }
    final topTechnician = technicianActivity.entries.isNotEmpty
        ? technicianActivity.entries.reduce((a, b) => a.value > b.value ? a : b)
        : null;

    // Recent reports (last 30 days)
    final recentReports = reports.where((r) => r.fecha.isAfter(thirtyDaysAgo)).length;

    final activeTechnicians = users.where((user) {
      return user.role == UserRole.technician &&
          user.isActive == true;
    }).length;

    return {
      'activeReports': activeReports,
      'avgResolutionTime': avgResolutionTime,
      'topMachine': topMachine,
      'topTechnician': topTechnician,
      'recentReports': recentReports,
      'totalMachines': machineFailures.length,
      'totalTechnicians': activeTechnicians,
      'criticalReports': reports.where((r) => r.maquinaDetenida && (r.status == ReportStatus.open || r.status == ReportStatus.inProgress)).length,
    };
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Dashboard - ${widget.user.displayName}'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _loadDashboardData,
          child: const Icon(CupertinoIcons.refresh),
        ),
      ),
      child: SafeArea(
        child: _isLoading
            ? const Center(child: CupertinoActivityIndicator())
            : RefreshControl(
          onRefresh: _loadDashboardData,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildKPICards(),
                const SizedBox(height: 24),
                _buildChartSection(),
                const SizedBox(height: 24),
                _buildRecentActivity(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKPICards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Indicadores Clave',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        // First row
        Row(
          children: [
            Expanded(
              child: _buildKPICard(
                'Reportes Activos',
                _kpiData['activeReports']?.toString() ?? '0',
                CupertinoColors.systemOrange,
                CupertinoIcons.exclamationmark_circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKPICard(
                'Críticos',
                _kpiData['criticalReports']?.toString() ?? '0',
                CupertinoColors.systemRed,
                CupertinoIcons.exclamationmark_triangle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Second row
        Row(
          children: [
            Expanded(
              child: _buildKPICard(
                'Tiempo Promedio',
                '${(_kpiData['avgResolutionTime'] ?? 0).toInt()} min',
                CupertinoColors.systemBlue,
                CupertinoIcons.clock,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKPICard(
                'Técnicos Activos',
                _kpiData['totalTechnicians']?.toString() ?? '0',
                CupertinoColors.systemGreen,
                CupertinoIcons.person_2,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKPICard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Análisis',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildAnalysisCard(
          'Máquina más Problemática',
          _kpiData['topMachine']?.key ?? 'N/A',
          '${_kpiData['topMachine']?.value ?? 0} reportes',
          CupertinoColors.systemRed,
          CupertinoIcons.gear_alt,
        ),
        const SizedBox(height: 12),
        _buildAnalysisCard(
          'Técnico más Activo',
          _getTechnicianName(_kpiData['topTechnician']?.key) ?? 'N/A',
          '${_kpiData['topTechnician']?.value ?? 0} reportes resueltos',
          CupertinoColors.systemGreen,
          CupertinoIcons.person_badge_plus,
        ),
      ],
    );
  }

  Widget _buildAnalysisCard(String title, String mainValue, String subValue, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CupertinoColors.systemGrey4),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: CupertinoColors.systemGrey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mainValue,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subValue,
                  style: const TextStyle(
                    fontSize: 14,
                    color: CupertinoColors.systemGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    final recentReports = _allReports
        .where((r) => r.fecha.isAfter(DateTime.now().subtract(const Duration(days: 7))))
        .take(5)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actividad Reciente',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        if (recentReports.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CupertinoColors.systemGrey6,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'No hay actividad reciente',
              textAlign: TextAlign.center,
              style: TextStyle(color: CupertinoColors.systemGrey),
            ),
          )
        else
          ...recentReports.map((report) => _buildActivityCard(report)),
      ],
    );
  }

  Widget _buildActivityCard(ReportModel report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CupertinoColors.systemGrey4),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _getStatusColor(report.status).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getStatusIcon(report.status),
              color: _getStatusColor(report.status),
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.apoyoEnLinea,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getStatusText(report.status),
                  style: TextStyle(
                    fontSize: 14,
                    color: _getStatusColor(report.status),
                  ),
                ),
                Text(
                  _formatDateTime(report.fecha),
                  style: const TextStyle(
                    fontSize: 12,
                    color: CupertinoColors.systemGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _getTechnicianName(String? technicianId) {
    if (technicianId == null) return null;
    final technician = _allUsers.firstWhere(
          (user) => user.uid == technicianId,
      orElse: () => AppUser(
        uid: '',
        email: '',
        role: UserRole.technician,
        displayName: 'Técnico',
        createdAt: DateTime.now(),
      ),
    );
    return technician.displayName;
  }

  Color _getStatusColor(ReportStatus status) {
    switch (status) {
      case ReportStatus.open:
        return CupertinoColors.systemOrange;
      case ReportStatus.inProgress:
        return CupertinoColors.systemBlue;
      case ReportStatus.completed:
        return CupertinoColors.systemGreen;
      default:
        return CupertinoColors.systemGrey;
    }
  }

  IconData _getStatusIcon(ReportStatus status) {
    switch (status) {
      case ReportStatus.open:
        return CupertinoIcons.exclamationmark_circle;
      case ReportStatus.inProgress:
        return CupertinoIcons.wrench;
      case ReportStatus.completed:
        return CupertinoIcons.checkmark_circle;
      default:
        return CupertinoIcons.circle;
    }
  }

  String _getStatusText(ReportStatus status) {
    switch (status) {
      case ReportStatus.open:
        return 'Abierto';
      case ReportStatus.inProgress:
        return 'En Progreso';
      case ReportStatus.completed:
        return 'Completado';
      default:
        return 'Desconocido';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _showErrorDialog(String message) {
    if (mounted) {
      showCupertinoDialog(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Error'),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              child: const Text('OK'),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
    }
  }
}

// Reusing the RefreshControl from the original code
class RefreshControl extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const RefreshControl({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        CupertinoSliverRefreshControl(
          onRefresh: onRefresh,
        ),
        SliverToBoxAdapter(child: child),
      ],
    );
  }
}
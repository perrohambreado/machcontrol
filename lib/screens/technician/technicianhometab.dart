import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/models/reportmodel.dart';
import 'package:machcontrol/screens/technician/technicianreportstab.dart';
import 'package:machcontrol/services/reportservice.dart';
import 'package:machcontrol/services/notificationservice.dart';
import 'package:machcontrol/screens/technician/completereportscreen.dart';

typedef Report = ReportModel;

class TechnicianHomeTab extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onNavigateToReports;

  const TechnicianHomeTab({
    Key? key,
    required this.user,
    this.onNavigateToReports,
  }) : super(key: key);

  @override
  State<TechnicianHomeTab> createState() => _TechnicianHomeTabState();
}

class _TechnicianHomeTabState extends State<TechnicianHomeTab> {
  final ReportService _reportService = ReportService();
  final NotificationService _notificationService = NotificationService();
  List<ReportModel> _openReports = [];
  List<ReportModel> _myActiveReports = [];
  bool _isLoading = true;
  bool _isNotificationsSubscribed = false; // Estado de suscripción

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _initializeNotifications(); // Agregar inicialización de notificaciones
  }

  // NUEVO: Método para inicializar notificaciones
  Future<void> _initializeNotifications() async {
    try {
      print('🚀 Inicializando notificaciones para técnico: ${widget.user.uid}');

      // 1. Verificar estado actual
      await _notificationService.checkNotificationStatus(widget.user.uid);

      // 2. Suscribir al técnico automáticamente
      await _notificationService.subscribeTechnicianToNotifications(widget.user.uid);

      // 3. Activar listener para refresh del token
      _notificationService.listenForTokenRefresh(widget.user.uid);

      setState(() {
        _isNotificationsSubscribed = true;
      });

      print('✅ Notificaciones inicializadas correctamente');

    } catch (e) {
      print('❌ Error inicializando notificaciones: $e');
      setState(() {
        _isNotificationsSubscribed = false;
      });
    }
  }

  Future<void> _loadDashboardData() async {
    try {
      setState(() => _isLoading = true);

      final openReports = await _reportService.getOpenReports();
      final myReports = await _reportService.getMyActiveReports(widget.user.uid);

      setState(() {
        _openReports = openReports;
        _myActiveReports = myReports;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        showCupertinoDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('Error'),
            content: Text('Error loading data: $e'),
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

  // NUEVO: Método para toggle de notificaciones
  Future<void> _toggleNotifications() async {
    try {
      if (_isNotificationsSubscribed) {
        await _notificationService.unsubscribeTechnicianFromNotifications(widget.user.uid);
        setState(() => _isNotificationsSubscribed = false);
        _showMessage('Notificaciones desactivadas');
      } else {
        await _notificationService.subscribeTechnicianToNotifications(widget.user.uid);
        _notificationService.listenForTokenRefresh(widget.user.uid);
        setState(() => _isNotificationsSubscribed = true);
        _showMessage('Notificaciones activadas');
      }
    } catch (e) {
      _showMessage('Error: $e');
    }
  }

  Future<void> _debugNotifications() async {
    try {
      await _notificationService.checkNotificationStatus(widget.user.uid);
      _showMessage('Ver consola para detalles de debug');
    } catch (e) {
      _showMessage('Error en debug: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Hola, ${widget.user.displayName ?? 'Técnico'}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 12),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.refresh),
              onPressed: _loadDashboardData,
            ),
          ],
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
                const SizedBox(height: 16),
                _buildStatsCards(),
                const SizedBox(height: 24),
                _buildQuickActions(),
                const SizedBox(height: 24),
                _buildRecentReports(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Notificaciones'),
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

  Widget _buildStatsCards() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Reportes Abiertos',
            _openReports.length.toString(),
            CupertinoColors.systemOrange,
            CupertinoIcons.exclamationmark_circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Mis Trabajos Activos',
            _myActiveReports.length.toString(),
            CupertinoColors.systemBlue,
            CupertinoIcons.wrench,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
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

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Acciones Rápidas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Ver Reportes',
                CupertinoIcons.doc_text,
                CupertinoColors.systemBlue,
                    () {
                  if (widget.onNavigateToReports != null) {
                    widget.onNavigateToReports!();
                  } else {
                    Navigator.push(
                      context,
                      CupertinoPageRoute(
                        builder: (context) => TechnicianReportsTab(user: widget.user),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Reportes Críticos',
                CupertinoIcons.exclamationmark_triangle,
                CupertinoColors.systemRed,
                    () {
                  _showCriticalReports();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: CupertinoColors.systemGrey6,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentReports() {
    final recentReports = _openReports.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Reportes Recientes',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (recentReports.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CupertinoColors.systemGrey6,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'No hay reportes pendientes',
              textAlign: TextAlign.center,
              style: TextStyle(color: CupertinoColors.systemGrey),
            ),
          )
        else
          ...recentReports.map((report) => _buildReportCard(report)),
      ],
    );
  }

  Widget _buildReportCard(ReportModel report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CupertinoColors.systemGrey4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  report.apoyoEnLinea,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (report.maquinaDetenida)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemRed,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'CRÍTICO',
                    style: TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_formatDate(report.fecha)} - ${_formatTime(report.hora)}',
            style: const TextStyle(
              fontSize: 14,
              color: CupertinoColors.systemGrey,
            ),
          ),
          if (report.comentarioFalla.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              report.comentarioFalla,
              style: const TextStyle(fontSize: 14),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          CupertinoButton(
            padding: EdgeInsets.zero,
            color: CupertinoColors.systemBlue,
            borderRadius: BorderRadius.circular(8),
            child: const Text('Tomar Reporte'),
            onPressed: () => _claimReport(report),
          ),
        ],
      ),
    );
  }

  void _showCriticalReports() {
    final criticalReports = _openReports.where((report) => report.maquinaDetenida).toList();

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Reportes Críticos'),
        message: Text('${criticalReports.length} máquinas detenidas'),
        actions: criticalReports.map((report) =>
            CupertinoActionSheetAction(
              child: Text(report.apoyoEnLinea),
              onPressed: () {
                Navigator.pop(context);
                _claimReport(report);
              },
            ),
        ).toList(),
        cancelButton: CupertinoActionSheetAction(
          child: const Text('Cancelar'),
          onPressed: () => Navigator.pop(context),
        ),
      ),
    );
  }

  Future<void> _claimReport(ReportModel report) async {
    try {
      // Show loading indicator
      showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CupertinoActivityIndicator(),
        ),
      );

      // Claim the report
      await _reportService.claimReport(report.id, widget.user.uid);

      // Close loading indicator
      if (mounted) Navigator.pop(context);

      // Reload dashboard data
      await _loadDashboardData();

      if (mounted) {
        // Navigate to complete report screen with updated report
        final updatedReport = _createUpdatedReport(report);

        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => CompleteReportScreen(
              user: widget.user,
              report: updatedReport,
            ),
          ),
        );
      }
    } catch (e) {
      // Close loading indicator if it's showing
      if (mounted) Navigator.pop(context);

      if (mounted) {
        showCupertinoDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('Error'),
            content: Text('No se pudo tomar el reporte: $e'),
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

  // Helper method to create updated report
  ReportModel _createUpdatedReport(ReportModel originalReport) {
    return originalReport.copyWith(
      status: ReportStatus.inProgress,
      technicianId: widget.user.uid,
      horaInicio: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Helper methods for formatting dates and times
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class RefreshControl extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const RefreshControl({
    Key? key,
    required this.child,
    required this.onRefresh,
  }) : super(key: key);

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
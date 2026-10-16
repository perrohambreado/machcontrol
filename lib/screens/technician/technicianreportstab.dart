import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import '../../models/reportmodel.dart';
import '../../services/reportservice.dart';
import '../../widgets/reportdetailmodal.dart';
import 'completereportscreen.dart';

class TechnicianReportsTab extends StatelessWidget {
  final AppUser user;

  const TechnicianReportsTab({Key? key, required this.user}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Todos los Reportes'),
      ),
      child: SafeArea(
        child: StreamBuilder<List<ReportModel>>(
          stream: ReportService().getAllReportsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CupertinoActivityIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('Error: ${snapshot.error}'),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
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
                      'No hay reportes disponibles',
                      style: TextStyle(
                        fontSize: 18,
                        color: CupertinoColors.systemGrey,
                      ),
                    ),
                  ],
                ),
              );
            }

            final reports = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: reports.length,
              itemBuilder: (context, index) {
                final report = reports[index];
                return _buildReportCard(context, report);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildReportCard(BuildContext context, ReportModel report) {
    final bool isMyReport = report.technicianId == user.uid;
    // Fixed: Added null check for technicianId
    final bool canTakeReport = report.status == ReportStatus.open &&
        (report.technicianId == null || report.technicianId!.isEmpty);
    final bool canCompleteReport = isMyReport && report.status == ReportStatus.inProgress;

    return GestureDetector(
      onTap: () => _handleReportTap(context, report),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(minHeight: 120),
        child: CupertinoListTile(
          backgroundColor: _getCardBackgroundColor(report),
          title: Text(
            report.identificadorUnico,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text('${report.apoyoEnLinea} - ${report.tipoFalla}'),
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
              if (report.technicianName != null && report.technicianName!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Asignado a: ${report.technicianName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isMyReport
                        ? CupertinoColors.activeBlue
                        : CupertinoColors.secondaryLabel,
                    fontWeight: isMyReport ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ],
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildStatusBadge(report.status, isMyReport),
              if (canTakeReport || canCompleteReport) ...[
                const SizedBox(height: 8),
                _buildActionIndicator(canTakeReport, canCompleteReport),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getCardBackgroundColor(ReportModel report) {
    if (report.technicianId == user.uid) {
      return CupertinoColors.activeBlue.withOpacity(0.1);
    } else if (report.maquinaDetenida && report.status == ReportStatus.open) {
      return CupertinoColors.systemRed.withOpacity(0.1);
    } else {
      return CupertinoColors.systemGrey6;
    }
  }

  Widget _buildStatusBadge(ReportStatus status, bool isMyReport) {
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildActionIndicator(bool canTake, bool canComplete) {
    if (canComplete) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: CupertinoColors.systemGreen.withOpacity(0.2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Completar',
          style: TextStyle(
            fontSize: 10,
            color: CupertinoColors.systemGreen,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else if (canTake) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: CupertinoColors.activeBlue.withOpacity(0.2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Tomar',
          style: TextStyle(
            fontSize: 10,
            color: CupertinoColors.activeBlue,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  void _handleReportTap(BuildContext context, ReportModel report) {
    final bool isMyReport = report.technicianId == user.uid;
    final bool canTakeReport = report.status == ReportStatus.open &&
        (report.technicianId == null || report.technicianId!.isEmpty);
    final bool canCompleteReport = isMyReport && report.status == ReportStatus.inProgress;

    if (canCompleteReport) {
      // Navigate directly to complete report screen
      Navigator.push(
        context,
        CupertinoPageRoute(
          builder: (context) => CompleteReportScreen(
            user: user,
            report: report,
          ),
        ),
      );
    } else if (canTakeReport) {
      // Show dialog to confirm taking the report
      _showTakeReportDialog(context, report);
    } else {
      // Show report details (read-only)
      _showReportDetails(context, report);
    }
  }

  void _showTakeReportDialog(BuildContext context, ReportModel report) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Tomar Reporte'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('¿Deseas tomar el reporte de ${report.apoyoEnLinea}?'),
            const SizedBox(height: 8),
            if (report.maquinaDetenida)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: CupertinoColors.systemRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.exclamationmark_triangle_fill,
                      size: 16,
                      color: CupertinoColors.systemRed,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'CRÍTICO: Máquina detenida',
                      style: TextStyle(
                        fontSize: 12,
                        color: CupertinoColors.systemRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Tomar Reporte'),
            onPressed: () {
              Navigator.pop(context);
              _takeReport(context, report);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _takeReport(BuildContext context, ReportModel report) async {
    try {
      // Show loading
      showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CupertinoActivityIndicator(),
        ),
      );

      await ReportService().assignReportToTechnician(
        reportId: report.id,
        technicianId: user.uid,
        technicianName: user.displayName ?? 'Técnico',
      );

      if (context.mounted) {
        Navigator.pop(context);

        final updatedReport = report.copyWith(
          technicianId: user.uid,
          technicianName: user.displayName ?? 'Técnico',
          status: ReportStatus.inProgress,
        );

        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => CompleteReportScreen(
              user: user,
              report: updatedReport,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);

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

  void _showReportDetails(BuildContext context, ReportModel report) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => ReportDetailModal(report: report),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
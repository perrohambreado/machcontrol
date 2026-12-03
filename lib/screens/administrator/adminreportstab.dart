import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import '../../models/reportmodel.dart';
import '../../services/reportservice.dart';
import '../../widgets/reportdetailmodal.dart';

class AdminReportsTab extends StatelessWidget {
  final AppUser user;

  const AdminReportsTab({super.key, required this.user});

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
            // Sort reports by date (newest first)
            reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));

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
    final bool hasAssignedTechnician = report.technicianId != null && report.technicianId!.isNotEmpty;

    return GestureDetector(
      onTap: () => _showReportDetails(context, report),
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
              if (hasAssignedTechnician) ...[
                const SizedBox(height: 2),
                Text(
                  'Asignado a: ${report.technicianName ?? 'Técnico'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CupertinoColors.activeBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 2),
                Text(
                  'Sin asignar',
                  style: TextStyle(
                    fontSize: 12,
                    color: CupertinoColors.systemGrey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              // Show completion time if available
              if (report.horaFinalizacion != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Completado: ${_formatDateTime(report.horaFinalizacion!)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CupertinoColors.systemGreen,
                  ),
                ),
              ],
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildStatusBadge(report.status),
              const SizedBox(height: 8),
              // Show priority indicator for critical reports
              if (report.maquinaDetenida && report.status != ReportStatus.completed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemRed.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'CRÍTICO',
                    style: TextStyle(
                      fontSize: 10,
                      color: CupertinoColors.systemRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              // Show view details indicator
              const SizedBox(height: 4),
              const Icon(
                CupertinoIcons.eye,
                size: 16,
                color: CupertinoColors.systemGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getCardBackgroundColor(ReportModel report) {
    // Color coding for different report states
    if (report.status == ReportStatus.completed) {
      return CupertinoColors.systemGreen.withValues(alpha: 0.1);
    } else if (report.maquinaDetenida && report.status == ReportStatus.open) {
      return CupertinoColors.systemRed.withValues(alpha: 0.1);
    } else if (report.status == ReportStatus.inProgress) {
      return CupertinoColors.activeBlue.withValues(alpha: 0.1);
    } else if (report.status == ReportStatus.cancelled) {
      return CupertinoColors.systemGrey.withValues(alpha: 0.1);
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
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
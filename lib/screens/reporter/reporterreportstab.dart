import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';

import '../../models/reportmodel.dart';
import '../../services/reportservice.dart';
import '../../widgets/reportdetailmodal.dart';

class ReporterReportsTab extends StatelessWidget {
  final AppUser user;

  const ReporterReportsTab({Key? key, required this.user}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Mis Reportes'),
      ),
      child: SafeArea(
        child: StreamBuilder<List<ReportModel>>(
          stream: ReportService().getReporterReports(user.uid),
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
                      'No tienes reportes',
                      style: TextStyle(
                        fontSize: 18,
                        color: CupertinoColors.systemGrey,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Escanea un código QR para crear tu primer reporte',
                      style: TextStyle(
                        fontSize: 14,
                        color: CupertinoColors.systemGrey2,
                      ),
                      textAlign: TextAlign.center,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      constraints: const BoxConstraints(minHeight: 120),
      child: CupertinoListTile(
        backgroundColor: CupertinoColors.systemGrey6,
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
          ],
        ),
        trailing: _buildStatusBadge(report.status),
        onTap: () => _showReportDetails(context, report),
      ),
    );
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
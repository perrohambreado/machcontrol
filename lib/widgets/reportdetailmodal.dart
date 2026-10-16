import 'package:flutter/cupertino.dart';

import '../models/reportmodel.dart';

class ReportDetailModal extends StatelessWidget {
  final ReportModel report;

  const ReportDetailModal({Key? key, required this.report}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoActionSheet(
      title: Text(
        'Reporte ${report.identificadorUnico}',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      message: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Máquina', report.apoyoEnLinea),
            _buildDetailRow('Tipo de Falla', report.tipoFalla),
            _buildDetailRow(
              'Estado de Máquina',
              report.maquinaDetenida ? 'Detenida' : 'Funcionando',
            ),
            _buildDetailRow('Fecha', _formatDate(report.fecha)),
            _buildDetailRow('Hora', _formatTime(report.hora)),
            _buildDetailRow('Comentario', report.comentarioFalla),
            _buildDetailRow('Estado', _getStatusText(report.status)),
            if (report.atendio != null)
              _buildDetailRow('Atendido por', report.atendio!),
            if (report.horaInicio != null)
              _buildDetailRow('Inicio Trabajo', _formatDateTime(report.horaInicio!)),
            if (report.horaFinalizacion != null)
              _buildDetailRow('Fin Trabajo', _formatDateTime(report.horaFinalizacion!)),
            if (report.descripcionTrabajo != null)
              _buildDetailRow('Trabajo Realizado', report.descripcionTrabajo!),
            if (report.tiempoMuerto != null)
              _buildDetailRow('Tiempo Muerto', _formatTiempoMuerto(report.tiempoMuerto!)),
          ],
        ),
      ),
      actions: [
        CupertinoActionSheetAction(
          child: const Text('Cerrar'),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatTime(DateTime time) {
    return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime dateTime) {
    return '${_formatDate(dateTime)} ${_formatTime(dateTime)}';
  }

  String _getStatusText(ReportStatus status) {
    switch (status) {
      case ReportStatus.open:
        return 'Abierto';
      case ReportStatus.inProgress:
        return 'En Progreso';
      case ReportStatus.completed:
        return 'Completado';
      case ReportStatus.cancelled:
        return 'Cancelado';
    }
  }

  String _formatMinutesToReadableTime(int totalMinutes) {
    if (totalMinutes < 0) {
      return "0 min";
    }

    final days = totalMinutes ~/ (24 * 60);
    final hours = (totalMinutes % (24 * 60)) ~/ 60;
    final minutes = totalMinutes % 60;

    List<String> parts = [];

    if (days > 0) {
      parts.add("${days}d");
    }

    if (hours > 0 || days > 0) {
      parts.add("${hours}h");
    }

    if (minutes > 0 || parts.isEmpty) {
      parts.add("${minutes}min");
    }

    return parts.join(" ");
  }

  int _convertTimeStringToMinutes(String timeString) {
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return 0;

      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);

      return (hours * 60) + minutes;
    } catch (e) {
      return 0;
    }
  }

  String _formatTiempoMuerto(dynamic tiempoMuerto) {
    int totalMinutes = 0;

    if (tiempoMuerto is int) {
      totalMinutes = tiempoMuerto;
    } else if (tiempoMuerto is String) {
      totalMinutes = _convertTimeStringToMinutes(tiempoMuerto);
    }

    final readableTime = _formatMinutesToReadableTime(totalMinutes);

    if (tiempoMuerto is String) {
      return '$readableTime ($tiempoMuerto)';
    } else {
      return '$readableTime ($totalMinutes min)';
    }
  }
}
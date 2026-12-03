import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/reportmodel.dart';
import 'notificationservice.dart'; // Import the notification service

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();
  final NotificationService _notificationService = NotificationService();

  // Crea un nuevo reporte.
  // `notificationWarning` es null si se avisó a los técnicos.
  Future<({String reportId, String? notificationWarning})> createReport({
    required String apoyoEnLinea,
    required String tipoFalla,
    required String comentarioFalla,
    required bool maquinaDetenida,
    required String reporterId,
  }) async {
    try {
      final now = DateTime.now();
      final reportId = _uuid.v4();
      final identificadorUnico = _generateUniqueIdentifier();

      final report = ReportModel(
        id: reportId,
        identificadorUnico: identificadorUnico,
        fecha: now,
        hora: now,
        maquinaDetenida: maquinaDetenida,
        apoyoEnLinea: apoyoEnLinea,
        comentarioFalla: comentarioFalla,
        tipoFalla: tipoFalla,
        status: ReportStatus.open,
        reporterId: reporterId,
        createdAt: now,
      );

      await _firestore.collection('reports').doc(reportId).set(report.toMap());

      // Send notification to technicians about the new report
      // El backend arma el mismo texto; se manda también desde aquí por si
      // el backend desplegado todavía es la versión anterior.
      final machineName = apoyoEnLinea.trim().isEmpty ? 'Máquina sin nombre' : apoyoEnLinea.trim();
      final status = maquinaDetenida ? 'Máquina detenida' : 'No crítico';
      final failure = tipoFalla.trim();
      final notificationWarning = await _notificationService.sendNewReportNotification(
        title: maquinaDetenida ? '🔴 CRÍTICO: $machineName detenida' : 'Nuevo reporte: $machineName',
        body: failure.isEmpty
            ? '$status. Toca para ver el reporte.'
            : '$failure · $status. Toca para ver el reporte.',
        reportId: reportId,
        reportType: tipoFalla,
        machine: apoyoEnLinea,
        isMachineStopped: maquinaDetenida,
      );

      return (reportId: reportId, notificationWarning: notificationWarning);
    } catch (e) {
      throw Exception('Error creando reporte: $e');
    }
  }

  Future<void> completeReport({
    required String reportId,
    required String tipoFalla,
    required bool maquinaDetenidaConfirmacion,
    required String descripcionTrabajo,
    required String horaFinalizacion,
    required String tiempoMuerto,
    required String atendio,
  }) async {
    try {
      final now = DateTime.now();
      final horaFinalizacionDateTime = _parseTimeToDateTime(horaFinalizacion);
      final tiempoMuertoMinutes = _parseTimeToMinutes(tiempoMuerto);

      await _firestore.collection('reports').doc(reportId).update({
        'status': ReportStatus.completed.name,
        'tipoFalla': tipoFalla,
        'descripcionTrabajo': descripcionTrabajo,
        'horaFinalizacion': horaFinalizacionDateTime.toIso8601String(),
        'tiempoMuerto': tiempoMuertoMinutes,
        'atendio': atendio,
        'updatedAt': now.toIso8601String(),
      });
    } catch (e) {
      throw Exception('Error completando reporte: $e');
    }
  }

  Future<void> startWorkOnReport({
    required String reportId,
    required String technicianId,
  }) async {
    try {
      final now = DateTime.now();

      await _firestore.collection('reports').doc(reportId).update({
        'status': ReportStatus.inProgress.name,
        'technicianId': technicianId,
        'horaInicio': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });
    } catch (e) {
      throw Exception('Error al iniciar el reporte: $e');
    }
  }

  Future<void> claimReport(String reportId, String technicianId) async {
    await startWorkOnReport(reportId: reportId, technicianId: technicianId);
  }

  Future<void> assignReportToTechnician({
    required String reportId,
    required String technicianId,
    required String technicianName,
  }) async {
    final now = DateTime.now();

    await _firestore.collection('reports').doc(reportId).update({
      'status': ReportStatus.inProgress.name,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'horaInicio': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
    });
  }

  Stream<List<ReportModel>> getReporterReports(String reporterId) {
    return _firestore
        .collection('reports')
        .where('reporterId', isEqualTo: reporterId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList());
  }

  Future<List<ReportModel>> getOpenReports() async {
    final snapshot = await _firestore
        .collection('reports')
        .where('status', isEqualTo: ReportStatus.open.name)
        .orderBy('createdAt', descending: false)
        .get();

    return snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList();
  }

  Stream<List<ReportModel>> getOpenReportsStream() {
    return _firestore
        .collection('reports')
        .where('status', isEqualTo: ReportStatus.open.name)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList());
  }

  Future<List<ReportModel>> getMyActiveReports(String technicianId) async {
    final snapshot = await _firestore
        .collection('reports')
        .where('technicianId', isEqualTo: technicianId)
        .where('status', isEqualTo: ReportStatus.inProgress.name)
        .orderBy('horaInicio', descending: false)
        .get();

    return snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList();
  }

  Stream<List<ReportModel>> getTechnicianInProgressReports(String technicianId) {
    return _firestore
        .collection('reports')
        .where('technicianId', isEqualTo: technicianId)
        .where('status', isEqualTo: ReportStatus.inProgress.name)
        .orderBy('horaInicio', descending: false)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList());
  }

  Future<List<ReportModel>> getAllTechnicianReports(String technicianId) async {
    final snapshot = await _firestore
        .collection('reports')
        .where('technicianId', isEqualTo: technicianId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList();
  }

  Stream<List<ReportModel>> getAllReportsStream() {
    return _firestore
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList());
  }

  Future<List<ReportModel>> getAllReports() async {
    final snapshot = await _firestore
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList();
  }

  Future<ReportModel?> getReportById(String reportId) async {
    final doc = await _firestore.collection('reports').doc(reportId).get();
    if (doc.exists) {
      return ReportModel.fromMap(doc.data()!);
    }
    return null;
  }

  Stream<ReportModel?> getReportByIdStream(String reportId) {
    return _firestore.collection('reports').doc(reportId).snapshots().map((doc) {
      if (doc.exists) {
        return ReportModel.fromMap(doc.data()!);
      }
      return null;
    });
  }

  Future<void> cancelReport(String reportId, String reason) async {
    final now = DateTime.now();

    await _firestore.collection('reports').doc(reportId).update({
      'status': ReportStatus.cancelled.name,
      'cancellationReason': reason,
      'updatedAt': now.toIso8601String(),
    });
  }

  Stream<List<ReportModel>> getReportsByStatus(ReportStatus status) {
    return _firestore
        .collection('reports')
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList());
  }

  Stream<List<ReportModel>> getReportsByDateRange(DateTime startDate, DateTime endDate) {
    return _firestore
        .collection('reports')
        .where('createdAt', isGreaterThanOrEqualTo: startDate.toIso8601String())
        .where('createdAt', isLessThanOrEqualTo: endDate.toIso8601String())
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => ReportModel.fromMap(doc.data())).toList());
  }

  // Helpers

  DateTime _parseTimeToDateTime(String timeString) {
    try {
      final now = DateTime.now();
      final parts = timeString.split(':');
      return DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
    } catch (e) {
      return DateTime.now();
    }
  }

  int _parseTimeToMinutes(String timeString) {
    try {
      final parts = timeString.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    } catch (e) {
      return 0;
    }
  }

  String _generateUniqueIdentifier() {
    final now = DateTime.now();
    final dateStr = now.toIso8601String().substring(0, 10).replaceAll('-', '');
    final timeStr = now.millisecondsSinceEpoch.toString().substring(8);
    return 'RPT$dateStr$timeStr';
  }
}
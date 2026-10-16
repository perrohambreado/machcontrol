class ReportModel {
  final String id;
  final String identificadorUnico;
  final DateTime fecha;
  final DateTime hora;
  final bool maquinaDetenida;
  final String apoyoEnLinea;
  final String comentarioFalla;
  final String tipoFalla;
  final ReportStatus status;
  final String reporterId;
  final String? technicianId;
  final String? technicianName; // Added this field
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Technician fields
  final DateTime? horaInicio;
  final DateTime? horaFinalizacion;
  final String? descripcionTrabajo;
  final int? tiempoMuerto; // in minutes
  final String? atendio;

  ReportModel({
    required this.id,
    required this.identificadorUnico,
    required this.fecha,
    required this.hora,
    required this.maquinaDetenida,
    required this.apoyoEnLinea,
    required this.comentarioFalla,
    required this.tipoFalla,
    this.status = ReportStatus.open,
    required this.reporterId,
    this.technicianId,
    this.technicianName, // Added this parameter
    required this.createdAt,
    this.updatedAt,
    this.horaInicio,
    this.horaFinalizacion,
    this.descripcionTrabajo,
    this.tiempoMuerto,
    this.atendio,
  });

  factory ReportModel.fromMap(Map<String, dynamic> map) {
    return ReportModel(
      id: map['id'] ?? '',
      identificadorUnico: map['identificadorUnico'] ?? '',
      fecha: DateTime.parse(map['fecha']),
      hora: DateTime.parse(map['hora']),
      maquinaDetenida: map['maquinaDetenida'] ?? false,
      apoyoEnLinea: map['apoyoEnLinea'] ?? '',
      comentarioFalla: map['comentarioFalla'] ?? '',
      tipoFalla: map['tipoFalla'] ?? '',
      status: ReportStatus.values.byName(map['status'] ?? 'open'),
      reporterId: map['reporterId'] ?? '',
      technicianId: map['technicianId'],
      technicianName: map['technicianName'], // Added this line
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : null,
      horaInicio: map['horaInicio'] != null ? DateTime.parse(map['horaInicio']) : null,
      horaFinalizacion: map['horaFinalizacion'] != null ? DateTime.parse(map['horaFinalizacion']) : null,
      descripcionTrabajo: map['descripcionTrabajo'],
      tiempoMuerto: map['tiempoMuerto'],
      atendio: map['atendio'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'identificadorUnico': identificadorUnico,
      'fecha': fecha.toIso8601String(),
      'hora': hora.toIso8601String(),
      'maquinaDetenida': maquinaDetenida,
      'apoyoEnLinea': apoyoEnLinea,
      'comentarioFalla': comentarioFalla,
      'tipoFalla': tipoFalla,
      'status': status.name,
      'reporterId': reporterId,
      'technicianId': technicianId,
      'technicianName': technicianName, // Added this line
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'horaInicio': horaInicio?.toIso8601String(),
      'horaFinalizacion': horaFinalizacion?.toIso8601String(),
      'descripcionTrabajo': descripcionTrabajo,
      'tiempoMuerto': tiempoMuerto,
      'atendio': atendio,
    };
  }

  ReportModel copyWith({
    String? id,
    String? identificadorUnico,
    DateTime? fecha,
    DateTime? hora,
    bool? maquinaDetenida,
    String? apoyoEnLinea,
    String? comentarioFalla,
    String? tipoFalla,
    ReportStatus? status,
    String? reporterId,
    String? technicianId,
    String? technicianName, // Added this parameter
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? horaInicio,
    DateTime? horaFinalizacion,
    String? descripcionTrabajo,
    int? tiempoMuerto,
    String? atendio,
  }) {
    return ReportModel(
      id: id ?? this.id,
      identificadorUnico: identificadorUnico ?? this.identificadorUnico,
      fecha: fecha ?? this.fecha,
      hora: hora ?? this.hora,
      maquinaDetenida: maquinaDetenida ?? this.maquinaDetenida,
      apoyoEnLinea: apoyoEnLinea ?? this.apoyoEnLinea,
      comentarioFalla: comentarioFalla ?? this.comentarioFalla,
      tipoFalla: tipoFalla ?? this.tipoFalla,
      status: status ?? this.status,
      reporterId: reporterId ?? this.reporterId,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName, // Added this line
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      horaInicio: horaInicio ?? this.horaInicio,
      horaFinalizacion: horaFinalizacion ?? this.horaFinalizacion,
      descripcionTrabajo: descripcionTrabajo ?? this.descripcionTrabajo,
      tiempoMuerto: tiempoMuerto ?? this.tiempoMuerto,
      atendio: atendio ?? this.atendio,
    );
  }
}

enum ReportStatus { open, inProgress, completed, cancelled }
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/models/reportmodel.dart';
import 'package:machcontrol/services/reportservice.dart';

class CompleteReportScreen extends StatefulWidget {
  final AppUser user;
  final ReportModel report;

  const CompleteReportScreen({
    Key? key,
    required this.user,
    required this.report,
  }) : super(key: key);

  @override
  State<CompleteReportScreen> createState() => _CompleteReportScreenState();
}

class _CompleteReportScreenState extends State<CompleteReportScreen> {
  final TextEditingController _descripcionTrabajoController = TextEditingController();
  final TextEditingController _atendioController = TextEditingController();

  final ReportService _reportService = ReportService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? selectedTipoFalla;
  bool? maquinaDetenidaConfirmacion;
  bool isSubmitting = false;
  bool isLoadingMachineData = true;

  List<String> failureTypes = [];
  Map<String, dynamic>? machineData;

  final FocusNode _descripcionFocusNode = FocusNode();
  final FocusNode _atendioFocusNode = FocusNode();

  bool _isDescripcionFocused = false;
  bool _isAtendioFocused = false;

  @override
  void initState() {
    super.initState();

    selectedTipoFalla = widget.report.tipoFalla;
    maquinaDetenidaConfirmacion = widget.report.maquinaDetenida;

    _atendioController.text = widget.user.displayName ?? '';

    _descripcionFocusNode.addListener(() {
      setState(() {
        _isDescripcionFocused = _descripcionFocusNode.hasFocus;
      });
    });

    _atendioFocusNode.addListener(() {
      setState(() {
        _isAtendioFocused = _atendioFocusNode.hasFocus;
      });
    });

    _loadMachineData();
  }

  Future<void> _loadMachineData() async {
    try {
      final machineQuery = await _firestore
          .collection('machines')
          .where('name', isEqualTo: widget.report.apoyoEnLinea)
          .limit(1)
          .get();

      if (machineQuery.docs.isNotEmpty) {
        final machineDoc = machineQuery.docs.first;
        machineData = machineDoc.data();

        final List<dynamic> failureTypesData = machineData?['failureTypes'] ?? [];
        failureTypes = failureTypesData.cast<String>();

        if (failureTypes.isNotEmpty) {
          if (!failureTypes.contains(selectedTipoFalla)) {
            selectedTipoFalla = failureTypes.first;
          }
        }
      }
    } catch (e) {
      print('Error loading machine data: $e');
    } finally {
      setState(() {
        isLoadingMachineData = false;
      });
    }
  }

  @override
  void dispose() {
    _descripcionTrabajoController.dispose();
    _atendioController.dispose();
    _descripcionFocusNode.dispose();
    _atendioFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoNavigationBarBackButton(
          onPressed: () => Navigator.pop(context),
        ),
        middle: const Text('Completar Reporte'),
      ),
      child: SafeArea(
        child: isLoadingMachineData
            ? const Center(child: CupertinoActivityIndicator())
            : SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildReportInfo(),
              const SizedBox(height: 30),
              _buildFailureTypeSelector(),
              const SizedBox(height: 30),
              _buildMachineStoppedConfirmation(),
              const SizedBox(height: 30),
              _buildDescripcionTrabajoField(),
              const SizedBox(height: 30),
              _buildAtendioField(),
              const SizedBox(height: 32),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Información del Reporte',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ID: ${widget.report.identificadorUnico}',
            style: const TextStyle(fontSize: 14, color: CupertinoColors.systemGrey),
          ),
          const SizedBox(height: 4),
          Text(
            'Máquina: ${widget.report.apoyoEnLinea}',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Fecha: ${widget.report.fecha.day}/${widget.report.fecha.month}/${widget.report.fecha.year}',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Hora de Reporte: ${widget.report.hora.hour}:${widget.report.hora.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Comentario Original:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.report.comentarioFalla,
            style: const TextStyle(
              fontSize: 14,
              color: CupertinoColors.systemGrey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailureTypeSelector() {
    if (failureTypes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tipo de Falla',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Desliza para seleccionar una opción',
          style: TextStyle(
            fontSize: 14,
            color: CupertinoColors.systemGrey,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(12),
          ),
          child: CupertinoPicker(
            itemExtent: 40,
            scrollController: FixedExtentScrollController(
              initialItem: failureTypes.indexOf(selectedTipoFalla ?? failureTypes.first),
            ),
            onSelectedItemChanged: (index) {
              setState(() {
                selectedTipoFalla = failureTypes[index];
              });
            },
            children: failureTypes
                .map((type) => Center(
              child: Text(
                type,
                style: const TextStyle(fontSize: 16),
              ),
            ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMachineStoppedConfirmation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '¿La máquina está detenida?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => maquinaDetenidaConfirmacion = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: maquinaDetenidaConfirmacion == true
                          ? CupertinoColors.systemRed
                          : CupertinoColors.systemGrey5,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        'Sí',
                        style: TextStyle(
                          color: maquinaDetenidaConfirmacion == true
                              ? CupertinoColors.white
                              : CupertinoColors.label,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => maquinaDetenidaConfirmacion = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: maquinaDetenidaConfirmacion == false
                          ? CupertinoColors.systemGreen
                          : CupertinoColors.systemGrey5,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        'No',
                        style: TextStyle(
                          color: maquinaDetenidaConfirmacion == false
                              ? CupertinoColors.white
                              : CupertinoColors.label,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDescripcionTrabajoField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Descripción del Trabajo Realizado',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: _descripcionTrabajoController,
          focusNode: _descripcionFocusNode,
          maxLines: 4,
          placeholder: _isDescripcionFocused ? null : 'Describe el trabajo realizado...',
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    );
  }

  Widget _buildAtendioField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Atendido Por',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: _atendioController,
          focusNode: _atendioFocusNode,
          placeholder: _isAtendioFocused ? null : 'Nombre del técnico',
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton(
        color: CupertinoColors.activeBlue,
        onPressed: isSubmitting ? null : _submitReport,
        child: isSubmitting
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 8),
            Text(
              'Completar Reporte',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitReport() async {
    if (selectedTipoFalla == null) {
      _showErrorDialog('Por favor selecciona un tipo de falla');
      return;
    }

    if (maquinaDetenidaConfirmacion == null) {
      _showErrorDialog('Por favor confirma el estado de la máquina');
      return;
    }

    if (_descripcionTrabajoController.text.trim().isEmpty) {
      _showErrorDialog('Por favor ingresa la descripción del trabajo');
      return;
    }

    if (_atendioController.text.trim().isEmpty) {
      _showErrorDialog('Por favor ingresa quién atendió el reporte');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      // Set current time as completion time
      final now = DateTime.now();
      final horaFinalizacion = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      // Calculate tiempo muerto (dead time)
      final reportDateTime = DateTime(
        widget.report.fecha.year,
        widget.report.fecha.month,
        widget.report.fecha.day,
        widget.report.hora.hour,
        widget.report.hora.minute,
      );

      final completionDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute,
      );

      final difference = completionDateTime.difference(reportDateTime);
      final hours = difference.inHours;
      final minutes = difference.inMinutes % 60;

      // Format as HH:MM for storage
      final tiempoMuerto = '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';

      await _reportService.completeReport(
        reportId: widget.report.id,
        tipoFalla: selectedTipoFalla!,
        maquinaDetenidaConfirmacion: maquinaDetenidaConfirmacion!,
        descripcionTrabajo: _descripcionTrabajoController.text.trim(),
        horaFinalizacion: horaFinalizacion,
        tiempoMuerto: tiempoMuerto,
        atendio: _atendioController.text.trim(),
      );

      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Error al completar el reporte: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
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

  void _showSuccessDialog() {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Éxito'),
        content: const Text('Reporte completado correctamente'),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(); // Go back to the previous screen
            },
          ),
        ],
      ),
    );
  }

  String formatMinutesToReadableTime(int totalMinutes) {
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
}
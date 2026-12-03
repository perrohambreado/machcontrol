import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/screens/reporter/reporterdashboard.dart';
import '../../services/reportservice.dart';

class CreateReportScreen extends StatefulWidget {

  final AppUser user;
  final Map<String, dynamic> machineData;

  const CreateReportScreen({
    Key? key,
    required this.user,
    required this.machineData,
  }) : super(key: key);

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();

}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final TextEditingController _comentarioController = TextEditingController();
  final ReportService _reportService = ReportService();

  String? selectedFailureType;
  bool? maquinaDetenida; // Changed to nullable bool
  bool isSubmitting = false;

  final FocusNode _comentarioFocusNode = FocusNode();
  bool _isComentarioFocused = false;

  @override
  void initState() {
    super.initState();
    _comentarioFocusNode.addListener(() {
      setState(() {
        _isComentarioFocused = _comentarioFocusNode.hasFocus;
      });
    });

    // Set the initial failure type to the first item in the list
    final failureTypes = widget.machineData['failureTypes'] as List<String>;
    if (failureTypes.isNotEmpty) {
      selectedFailureType = failureTypes.first;
    }
  }

  @override
  void dispose() {
    _comentarioFocusNode.dispose();
    _comentarioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failureTypes = widget.machineData['failureTypes'] as List<String>;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoNavigationBarBackButton(
          onPressed: () => Navigator.pop(context),
        ),
        middle: const Text('Crear Reporte'),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMachineInfo(),
              const SizedBox(height: 30),
              _buildFailureTypeSelector(failureTypes),
              const SizedBox(height: 30),
              _buildMachineStoppedSelector(),
              const SizedBox(height: 30),
              _buildCommentField(),
              const SizedBox(height: 32),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),

    );
  }

  Widget _buildMachineInfo() {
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
            'Información de la Máquina',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Máquina: ${widget.machineData['machineName']}',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Fecha: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Hora: ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildFailureTypeSelector(List<String> failureTypes) {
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
            onSelectedItemChanged: (index) {
              setState(() {
                selectedFailureType = failureTypes[index];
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

  Widget _buildMachineStoppedSelector() {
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
                  onTap: () => setState(() => maquinaDetenida = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: maquinaDetenida == true
                          ? CupertinoColors.systemRed
                          : CupertinoColors.systemGrey5,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        'Sí',
                        style: TextStyle(
                          color: maquinaDetenida == true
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
                  onTap: () => setState(() => maquinaDetenida = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: maquinaDetenida == false
                          ? CupertinoColors.systemGreen
                          : CupertinoColors.systemGrey5,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        'No',
                        style: TextStyle(
                          color: maquinaDetenida == false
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

  Widget _buildCommentField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Comentario / Descripción de la Falla',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: _comentarioController,
          focusNode: _comentarioFocusNode,
          maxLines: 4,
          placeholder: _isComentarioFocused ? null : 'Describe la falla en detalle...',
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
              'Enviar Reporte',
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
    if (selectedFailureType == null) {
      _showErrorDialog('Por favor selecciona un tipo de falla');
      return;
    }

    if (maquinaDetenida == null) {
      _showErrorDialog('Por favor indica si la máquina está detenida');
      return;
    }

    if (_comentarioController.text.trim().isEmpty) {
      _showErrorDialog('Por favor ingresa un comentario');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final result = await _reportService.createReport(
        apoyoEnLinea: widget.machineData['machineName'],
        tipoFalla: selectedFailureType!,
        comentarioFalla: _comentarioController.text.trim(),
        maquinaDetenida: maquinaDetenida!,
        reporterId: widget.user.uid,
      );

      if (mounted) {
        _showSuccessDialog(notificationWarning: result.notificationWarning);
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Error al enviar el reporte: $e');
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

  void _showSuccessDialog({String? notificationWarning}) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Éxito'),
        content: Text(
          notificationWarning == null
              ? 'Reporte enviado correctamente'
              : 'Reporte guardado, pero: $notificationWarning',
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () {
              Navigator.of(context).pop();

              Navigator.of(context).pushAndRemoveUntil(
                CupertinoPageRoute(
                  builder: (context) => ReporterDashboard(user: widget.user),
                ),
                    (Route<dynamic> route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}
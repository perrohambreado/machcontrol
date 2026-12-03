import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:machcontrol/models/authentication.dart';

/// Formulario para que un administrador dé de alta un usuario nuevo.
/// Devuelve `true` al hacer pop si el usuario se creó.
class CreateUserScreen extends StatefulWidget {
  const CreateUserScreen({super.key});

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  UserRole _role = UserRole.technician;
  bool _saving = false;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validate() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (name.isEmpty) return 'Escribe el nombre del usuario.';
    if (!_emailRegex.hasMatch(email)) return 'Escribe un email válido.';
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    if (password != _confirmController.text) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  Future<void> _save() async {
    final validationError = _validate();
    if (validationError != null) {
      _showMessage('Revisa los datos', validationError);
      return;
    }

    setState(() => _saving = true);
    final error = await context.read<AuthService>().createUser(
      _emailController.text,
      _passwordController.text,
      _nameController.text,
      _role,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _showMessage('Error', error);
      return;
    }

    await _showMessage(
      'Usuario creado',
      '${_nameController.text.trim()} ya puede iniciar sesión con su email y contraseña.',
    );
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _showMessage(String title, String message) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? placeholder,
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: CupertinoColors.systemGrey,
            ),
          ),
          const SizedBox(height: 6),
          CupertinoTextField(
            controller: controller,
            placeholder: placeholder,
            obscureText: obscure,
            keyboardType: keyboardType,
            autocorrect: false,
            enabled: !_saving,
            padding: const EdgeInsets.all(12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Nuevo Usuario'),
        previousPageTitle: 'Usuarios',
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(
              label: 'Nombre',
              controller: _nameController,
              placeholder: 'Nombre completo',
            ),
            _field(
              label: 'Email',
              controller: _emailController,
              placeholder: 'correo@empresa.com',
              keyboardType: TextInputType.emailAddress,
            ),
            _field(
              label: 'Contraseña',
              controller: _passwordController,
              placeholder: 'Mínimo 6 caracteres',
              obscure: true,
            ),
            _field(
              label: 'Confirmar contraseña',
              controller: _confirmController,
              obscure: true,
            ),
            const Text(
              'Rol',
              style: TextStyle(fontSize: 14, color: CupertinoColors.systemGrey),
            ),
            const SizedBox(height: 6),
            CupertinoSlidingSegmentedControl<UserRole>(
              groupValue: _role,
              children: const {
                UserRole.reporter: Text('Reportero'),
                UserRole.technician: Text('Técnico'),
                UserRole.administrator: Text('Admin'),
              },
              onValueChanged: (role) {
                if (role != null && !_saving) setState(() => _role = role);
              },
            ),
            const SizedBox(height: 32),
            CupertinoButton.filled(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const CupertinoActivityIndicator(
                      color: CupertinoColors.white,
                    )
                  : const Text('Crear usuario'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '../models/authentication.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _showForgotPassword = false;

  /// Error de validación local (campos vacíos). Los errores de Firebase
  /// vienen de [AuthService.error].
  String? _localError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _signIn() async {
    final authService = context.read<AuthService>();
    authService.clearError();

    if (_emailController.text.trim().isEmpty) {
      setState(() => _localError = 'Ingresa tu correo.');
      return;
    }

    if (_passwordController.text.isEmpty) {
      setState(() => _localError = 'Ingresa tu contraseña.');
      return;
    }

    setState(() => _localError = null);
    // Si falla, AuthService.error se muestra en el recuadro rojo del formulario.
    await authService.signInWithEmailPassword(
      _emailController.text.trim(),
      _passwordController.text,
    );
  }

  void _sendPasswordReset() async {
    final authService = context.read<AuthService>();
    authService.clearError();

    if (_emailController.text.trim().isEmpty) {
      setState(() => _localError = 'Ingresa primero tu correo.');
      return;
    }

    setState(() => _localError = null);
    final success = await authService.resetPassword(_emailController.text.trim());

    if (success && mounted) {
      _showInfo(
        'Correo enviado',
        'Si existe una cuenta con ese correo, te llegará un enlace para restablecer tu contraseña.',
      );
      setState(() {
        _showForgotPassword = false;
      });
    }
  }

  /// Quita los mensajes de error en cuanto el usuario corrige los campos.
  void _clearErrors() {
    final authService = context.read<AuthService>();
    if (_localError != null) setState(() => _localError = null);
    if (authService.error != null) authService.clearError();
  }

  void _showInfo(String title, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String? message) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CupertinoColors.systemRed.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: CupertinoColors.systemRed.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                CupertinoIcons.exclamationmark_circle_fill,
                color: CupertinoColors.systemRed,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: CupertinoColors.systemRed,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      // Add resizeToAvoidBottomInset to handle keyboard
      resizeToAvoidBottomInset: true,
      child: SafeArea(
        child: SingleChildScrollView(
          // Add physics to improve scrolling behavior
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            // Ensure minimum height for proper centering
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom - 48,
            ),
            child: IntrinsicHeight(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Logo/Title
                  const Icon(
                    CupertinoIcons.gear_alt_fill,
                    size: 80,
                    color: CupertinoColors.systemBlue,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'MachControl',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: CupertinoColors.label,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Centro de gestión',
                    style: TextStyle(
                      fontSize: 16,
                      color: CupertinoColors.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Main Content
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _showForgotPassword ? _buildForgotPasswordView() : _buildSignInForm(),
                  ),

                  // Add some bottom padding to prevent cutting off
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSignInForm() {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Inicia Sesión',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.label,
              ),
            ),
            const SizedBox(height: 24),

            // Email Input
            CupertinoTextField(
              controller: _emailController,
              focusNode: _emailFocus,
              placeholder: 'Correo',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enabled: !authService.isLoading,
              onChanged: (_) => _clearErrors(),
              onSubmitted: (_) => _passwordFocus.requestFocus(),
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemFill,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(16),
            ),
            const SizedBox(height: 16),

            // Password Input
            CupertinoTextField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              placeholder: 'Contraseña',
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              enabled: !authService.isLoading,
              onChanged: (_) => _clearErrors(),
              onSubmitted: (_) => _signIn(),
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemFill,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(16),
              suffix: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  child: Icon(
                    _obscurePassword
                        ? CupertinoIcons.eye_slash_fill
                        : CupertinoIcons.eye_fill,
                    color: CupertinoColors.secondaryLabel,
                    size: 20,
                  ),
                ),
              ),
            ),
            _buildErrorBanner(_localError ?? authService.error),
            const SizedBox(height: 24),

            // Sign In Button
            SizedBox(
              width: double.infinity,
              child: CupertinoButton.filled(
                onPressed: authService.isLoading ? null : _signIn,
                child: authService.isLoading
                    ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                    : const Text('Iniciar Sesión'),
              ),
            ),

            const SizedBox(height: 16),

            // Forgot Password Button
            CupertinoButton(
              onPressed: authService.isLoading ? null : () {
                setState(() {
                  _showForgotPassword = true;
                  _localError = null;
                });
                authService.clearError();
              },
              child: const Text(
                '¿Olvidaste tu contraseña?',
                style: TextStyle(fontSize: 14),
              ),
            ),

          ],
        );
      },
    );
  }

  Widget _buildForgotPasswordView() {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              CupertinoIcons.lock_rotation,
              size: 64,
              color: CupertinoColors.systemBlue,
            ),
            const SizedBox(height: 16),
            const Text(
              'Restablecer contraseña',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.label,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ingresa tu dirección de correo electrónico y te enviaremos un enlace para restablecer tu contraseña.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: CupertinoColors.secondaryLabel,
              ),
            ),
            const SizedBox(height: 24),

            // Email Input (reused)
            CupertinoTextField(
              controller: _emailController,
              placeholder: 'Correo',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enabled: !authService.isLoading,
              onChanged: (_) => _clearErrors(),
              onSubmitted: (_) => _sendPasswordReset(),
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemFill,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(16),
            ),
            _buildErrorBanner(_localError ?? authService.error),
            const SizedBox(height: 24),

            // Send Reset Button
            SizedBox(
              width: double.infinity,
              child: CupertinoButton.filled(
                onPressed: authService.isLoading ? null : _sendPasswordReset,
                child: authService.isLoading
                    ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                    : const Text('Enviar enlace de restablecimiento'),
              ),
            ),

            const SizedBox(height: 16),

            // Back to Sign In
            CupertinoButton(
              onPressed: authService.isLoading ? null : () {
                setState(() {
                  _showForgotPassword = false;
                  _localError = null;
                });
                authService.clearError();
              },
              child: const Text('Volver a iniciar sesión'),
            ),

          ],
        );
      },
    );
  }
}
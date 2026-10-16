import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/authentication.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({Key? key}) : super(key: key);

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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _signIn() async {
    if (_emailController.text.trim().isEmpty) {
      _showAlert('Ingresa tu correo');
      return;
    }

    if (_passwordController.text.isEmpty) {
      _showAlert('Ingresa tu contraseña');
      return;
    }

    final authService = context.read<AuthService>();
    final success = await authService.signInWithEmailPassword(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (!success && authService.error != null) {
      _showAlert(authService.error!);
    }
  }

  void _sendPasswordReset() async {
    if (_emailController.text.trim().isEmpty) {
      _showAlert('Por favor, introduce primero tu dirección de correo electrónico.');
      return;
    }

    final authService = context.read<AuthService>();
    final success = await authService.resetPassword(_emailController.text.trim());

    if (success) {
      _showAlert('¡Correo de restablecimiento de contraseña enviado! Revisa tu correo.');
      setState(() {
        _showForgotPassword = false;
      });
    } else if (authService.error != null) {
      _showAlert(authService.error!);
    }
  }

  void _showAlert(String message) {
    if (mounted) {
      showCupertinoDialog(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: Text('Error'),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: Text('OK'),
            ),
          ],
        ),
      );
    }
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
                  minSize: 44,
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
                });
                authService.clearError();
              },
              child: const Text(
                '¿Olvidaste tu contraseña?',
                style: TextStyle(fontSize: 14),
              ),
            ),

            if (authService.error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.systemRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CupertinoColors.systemRed.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.exclamationmark_triangle_fill,
                      color: CupertinoColors.systemRed,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        authService.error!,
                        style: const TextStyle(
                          color: CupertinoColors.systemRed,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
              onSubmitted: (_) => _sendPasswordReset(),
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemFill,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(16),
            ),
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
                });
                authService.clearError();
              },
              child: const Text('Volver a iniciar sesión'),
            ),

            if (authService.error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.systemRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CupertinoColors.systemRed.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.exclamationmark_triangle_fill,
                      color: CupertinoColors.systemRed,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        authService.error!,
                        style: const TextStyle(
                          color: CupertinoColors.systemRed,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
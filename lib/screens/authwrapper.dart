import 'package:flutter/cupertino.dart';
import 'package:machcontrol/screens/reporter/reporterdashboard.dart';
import 'package:machcontrol/screens/reporter/reporterhometab.dart';
import 'package:machcontrol/screens/technician/techniciandashboard.dart';
import 'package:provider/provider.dart';
import '../models/authentication.dart';
import '../screens/signinscreen.dart';
import 'administrator/admindashboard.dart';
import 'homescreen.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initializeAuth();
  }

  void _initializeAuth() async {
    try {
      // Add a small delay to ensure Firebase is fully initialized
      await Future.delayed(const Duration(milliseconds: 500));

      // Force refresh the auth state
      final authService = context.read<AuthService>();
      if (mounted) {
        setState(() {
          _initError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initError = 'Firebase initialization error: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initError != null) {
      return CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  CupertinoIcons.exclamationmark_triangle_fill,
                  size: 64,
                  color: CupertinoColors.systemRed,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Error de Inicialización',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: CupertinoColors.label,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _initError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: CupertinoColors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: 24),
                CupertinoButton.filled(
                  onPressed: () {
                    setState(() {
                      _initError = null;
                    });
                    _initializeAuth();
                  },
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Consumer<AuthService>(
      builder: (context, authService, child) {
        // Show loading screen during authentication state changes
        if (authService.isLoading) {
          return const CupertinoPageScaffold(
            backgroundColor: CupertinoColors.systemGroupedBackground,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoActivityIndicator(radius: 20),
                  SizedBox(height: 16),
                  Text(
                    'Verificando autenticación...',
                    style: TextStyle(
                      color: CupertinoColors.secondaryLabel,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Check for authentication errors
        if (authService.error != null) {
          // Clear error and show sign in screen
          WidgetsBinding.instance.addPostFrameCallback((_) {
            authService.clearError();
          });
          return const SignInScreen();
        }

        // Show appropriate screen based on authentication state
        if (authService.isSignedIn && authService.currentUser != null) {
          // Direct role-based routing without nested Consumer
          final user = authService.currentUser!;

          // Debug print to verify navigation
          print('Usuario logueado: ${user.email}, Rol: ${user.role}');

          switch (user.role) {
            case UserRole.reporter:
              return ReporterDashboard(user: user);
            case UserRole.technician:
              return TechnicianDashboard(user: user);
            case UserRole.administrator:
            // Implementar cuando esté listo
              return AdminDashboard(user: user);
            default:
            // Fallback en caso de rol desconocido
              print('Rol desconocido: ${user.role}');
              return const SignInScreen();
          }
        } else {
          return const SignInScreen();
        }
      },
    );
  }
}
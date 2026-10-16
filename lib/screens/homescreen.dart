import 'package:flutter/cupertino.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import '../models/authentication.dart';
import 'package:machcontrol/firebase_options.dart';

class HomeScreen extends StatelessWidget {
  final AppUser user;

  const HomeScreen({Key? key, required this.user}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Bienvenido, ${user.displayName}'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.read<AuthService>().signOut(),
          child: const Text('Cerrar Sesión'),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getRoleIcon(user.role),
                size: 100,
                color: CupertinoColors.systemBlue,
              ),
              const SizedBox(height: 16),
              Text(
                '${user.role.name.toUpperCase()} DASHBOARD',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                user.email,
                style: const TextStyle(
                  fontSize: 16,
                  color: CupertinoColors.secondaryLabel,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Your role-specific interface will be built here',
                style: TextStyle(
                  fontSize: 14,
                  color: CupertinoColors.tertiaryLabel,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return CupertinoIcons.person;
      case UserRole.technician:
        return CupertinoIcons.wrench_fill;
      case UserRole.reporter:
        return CupertinoIcons.doc_text_fill;
    }
  }
}
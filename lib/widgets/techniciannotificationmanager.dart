// widgets/technician_notification_manager.dart
import 'package:flutter/material.dart';
import '../services/notificationservice.dart';
import '../models/authentication.dart';
import 'package:provider/provider.dart';

class TechnicianNotificationManager extends StatefulWidget {
  const TechnicianNotificationManager({super.key});

  @override
  State<TechnicianNotificationManager> createState() => _TechnicianNotificationManagerState();
}

class _TechnicianNotificationManagerState extends State<TechnicianNotificationManager> {
  final NotificationService _notificationService = NotificationService();
  bool _isSubscribed = false;
  bool _isLoading = false;
  String? _currentToken;

  @override
  void initState() {
    super.initState();
    _checkSubscriptionStatus();
  }

  Future<void> _checkSubscriptionStatus() async {
    setState(() => _isLoading = true);

    try {
      _currentToken = await _notificationService.getToken();
      // You can check if the user is subscribed by checking Firestore
      // For now, we'll assume they need to subscribe manually
      setState(() => _isSubscribed = _currentToken != null);
    } catch (e) {
      debugPrint('Error checking subscription status: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleSubscription() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;

    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      if (_isSubscribed) {
        await _notificationService.unsubscribeTechnicianFromNotifications(user.uid);
        setState(() => _isSubscribed = false);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notificaciones desactivadas'),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        await _notificationService.subscribeTechnicianToNotifications(user.uid);
        _notificationService.listenForTokenRefresh(user.uid);
        setState(() => _isSubscribed = true);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notificaciones activadas'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isSubscribed ? Icons.notifications_active : Icons.notifications_off,
                  color: _isSubscribed ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  'Notificaciones de Reportes',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _isSubscribed
                  ? 'Recibirás notificaciones cuando se creen nuevos reportes'
                  : 'Activa las notificaciones para recibir alertas de nuevos reportes',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _toggleSubscription,
                icon: _isLoading
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Icon(_isSubscribed ? Icons.notifications_off : Icons.notifications_active),
                label: Text(_isSubscribed ? 'Desactivar' : 'Activar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isSubscribed ? Colors.orange : Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            if (_currentToken != null) ...[
              const SizedBox(height: 12),
              ExpansionTile(
                title: const Text('Información Técnica'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: SelectableText(
                      'Token: ${_currentToken!.substring(0, 50)}...',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
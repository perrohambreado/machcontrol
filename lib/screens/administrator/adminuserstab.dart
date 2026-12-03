import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/screens/administrator/createuserscreen.dart';

class AdminUsersTab extends StatefulWidget {
  final AppUser currentUser;

  const AdminUsersTab({super.key, required this.currentUser});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<AppUser> _allUsers = [];
  List<AppUser> _filteredUsers = [];
  bool _isLoading = true;
  String _searchText = '';
  UserRole? _selectedFilter;
  int _selectedFilterIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      final querySnapshot = await _firestore.collection('users').get();

      final users = querySnapshot.docs
          .map((doc) => AppUser.fromFirestore(doc))
          .toList();

      setState(() {
        _allUsers = users;
        _filterUsers(); // Para aplicar filtro/search
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog('Error cargando usuarios: $e');
    }
  }

  void _filterUsers() {
    setState(() {
      _filteredUsers = _allUsers.where((user) {
        final searchLower = _searchText.toLowerCase();
        final matchesSearch = user.displayName.toLowerCase().contains(searchLower) ||
            user.email.toLowerCase().contains(searchLower);

        final matchesFilter = _selectedFilter == null || user.role == _selectedFilter;

        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  Future<void> _toggleUserStatus(AppUser user) async {
    final newStatus = !user.isActive;
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(newStatus ? 'Activar Usuario' : 'Desactivar Usuario'),
        content: Text(newStatus
            ? '${user.displayName} podrá volver a iniciar sesión.'
            : '${user.displayName} ya no podrá iniciar sesión ni recibirá notificaciones. Puedes reactivarlo cuando quieras.'),
        actions: [
          CupertinoDialogAction(child: const Text('Cancelar'), onPressed: () => Navigator.pop(context, false)),
          CupertinoDialogAction(
              isDestructiveAction: !newStatus,
              child: Text(newStatus ? 'Activar' : 'Desactivar'),
              onPressed: () => Navigator.pop(context, true)),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CupertinoActivityIndicator()),
    );

    try {
      await _firestore.collection('users').doc(user.uid).update({'isActive': newStatus});

      if (!mounted) return;
      Navigator.pop(context); // Cerrar loading

      // La tarjeta cambia de estado al recargar; no hace falta otro aviso.
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Cerrar loading
      _showErrorDialog('Error al cambiar estado: $e');
    }
  }

  Future<void> _openCreateUser() async {
    final created = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(builder: (_) => const CreateUserScreen()),
    );
    if (created == true) await _loadUsers();
  }

  void _showUserProfile(AppUser user) {
    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => UserProfileScreen(user: user)),
    );
  }

  void _showErrorDialog(String message) {
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(child: const Text('OK'), onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Gestión de Usuarios'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _loadUsers,
              child: const Icon(CupertinoIcons.refresh),
            ),
            CupertinoButton(
              padding: const EdgeInsets.only(left: 12),
              onPressed: _openCreateUser,
              child: const Icon(CupertinoIcons.person_add),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  CupertinoSearchTextField(
                    placeholder: 'Buscar por nombre o email',
                    onChanged: (value) {
                      _searchText = value;
                      _filterUsers();
                    },
                  ),
                  const SizedBox(height: 10),
                  CupertinoSlidingSegmentedControl<int>(
                    children: {
                      0: const Text('Todos'),
                      1: const Text('Admins'),
                      2: const Text('Técnicos'),
                      3: const Text('Reporteros'),
                    },
                    onValueChanged: (index) {
                      if (index != null) { // Asegurar que index no sea null
                        setState(() {
                          _selectedFilterIndex = index;
                          _selectedFilter = index == 0
                              ? null
                              : UserRole.values[index - 1];
                          _filterUsers();
                        });
                      }
                    },
                    groupValue: _selectedFilterIndex,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Mostrando ${_filteredUsers.length} de ${_allUsers.length} usuarios',
                    style: const TextStyle(color: CupertinoColors.systemGrey),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CupertinoActivityIndicator())
                  : _filteredUsers.isEmpty
                  ? const Center(
                      child: Text(
                        'No se encontraron usuarios',
                        style: TextStyle(color: CupertinoColors.systemGrey),
                      ),
                    )
                  : ListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: _filteredUsers.length,
                itemBuilder: (_, i) => _buildUserCard(_filteredUsers[i]),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(AppUser user) {
    final color = _getUserRoleColor(user.role);
    final isSelf = user.uid == widget.currentUser.uid;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showUserProfile(user),
      child: Opacity(
        // Los usuarios desactivados se ven atenuados para distinguirlos rápido.
        opacity: user.isActive ? 1 : 0.6,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
          decoration: BoxDecoration(
            color: CupertinoColors.systemBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: CupertinoColors.systemGrey5),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_getUserRoleIcon(user.role), color: color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSelf ? '${user.displayName} (tú)' : user.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _buildChip(_getUserRoleText(user.role), color),
                            _buildChip(
                              user.isActive ? 'Activo' : 'Inactivo',
                              user.isActive ? CupertinoColors.systemGreen : CupertinoColors.systemGrey,
                              icon: user.isActive
                                  ? CupertinoIcons.check_mark_circled_solid
                                  : CupertinoIcons.pause_circle_fill,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_right, size: 18, color: CupertinoColors.systemGrey3),
                ],
              ),
              const SizedBox(height: 10),
              Container(height: 1, color: CupertinoColors.systemGrey6),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(CupertinoIcons.calendar, size: 14, color: CupertinoColors.systemGrey),
                  const SizedBox(width: 6),
                  Text(
                    'Desde ${_formatDate(user.createdAt)}',
                    style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 13),
                  ),
                  const Spacer(),
                  // Un administrador no puede desactivarse a sí mismo (perdería
                  // el acceso), así que su propia tarjeta no lleva el botón.
                  if (!isSelf) _buildStatusButton(user),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  /// Botón suave (fondo tenue y texto del mismo color) en lugar de un botón
  /// rojo sólido: se lee bien y no compite con el resto de la tarjeta.
  Widget _buildStatusButton(AppUser user) {
    final deactivate = user.isActive;
    final color = deactivate ? CupertinoColors.systemRed : CupertinoColors.systemGreen;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      minimumSize: const Size(0, 32),
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
      onPressed: () => _toggleUserStatus(user),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            deactivate ? CupertinoIcons.person_crop_circle_badge_xmark : CupertinoIcons.person_crop_circle_badge_checkmark,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            deactivate ? 'Desactivar' : 'Activar',
            style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Color _getUserRoleColor(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return CupertinoColors.systemPurple;
      case UserRole.technician:
        return CupertinoColors.systemBlue;
      case UserRole.reporter:
        return CupertinoColors.systemOrange;
    }
  }

  IconData _getUserRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return CupertinoIcons.gear_alt;
      case UserRole.technician:
        return CupertinoIcons.wrench;
      case UserRole.reporter:
        return CupertinoIcons.doc_text;
    }
  }

  String _getUserRoleText(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return 'Administrador';
      case UserRole.technician:
        return 'Técnico';
      case UserRole.reporter:
        return 'Reportero';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class UserProfileScreen extends StatelessWidget {
  final AppUser user;

  const UserProfileScreen({super.key, required this.user});

  Color _getUserRoleColor(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return CupertinoColors.systemPurple;
      case UserRole.technician:
        return CupertinoColors.systemBlue;
      case UserRole.reporter:
        return CupertinoColors.systemOrange;
    }
  }

  IconData _getUserRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return CupertinoIcons.gear_alt;
      case UserRole.technician:
        return CupertinoIcons.wrench;
      case UserRole.reporter:
        return CupertinoIcons.doc_text;
    }
  }

  String _getUserRoleText(UserRole role) {
    switch (role) {
      case UserRole.administrator:
        return 'Administrador';
      case UserRole.technician:
        return 'Técnico';
      case UserRole.reporter:
        return 'Reportero';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final color = _getUserRoleColor(user.role);
    final icon = _getUserRoleIcon(user.role);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Perfil de Usuario'),
        previousPageTitle: 'Usuarios',
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Column(
                children: [
                  // Avatar circular con icono
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                          icon,
                          size: 48,
                          color: color
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(user.displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(user.email, style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text('Información General', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildDetailRow('Rol', _getUserRoleText(user.role)),
            _buildDetailRow('Estado', user.isActive ? 'Activo' : 'Inactivo'),
            _buildDetailRow('Fecha de Registro', _formatDate(user.createdAt)),
            _buildDetailRow('Última conexión', user.lastLoginAt != null ? _formatDate(user.lastLoginAt!) : 'N/A'),
          ]),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CupertinoColors.systemGrey5))),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 16)),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum UserRole { administrator, technician, reporter }

class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final UserRole role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.isActive = true,
    required this.createdAt,
    this.lastLoginAt,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      role: UserRole.values.firstWhere(
            (role) => role.name == data['role'],
        orElse: () => UserRole.reporter,
      ),
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'role': role.name,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
    };
  }
}

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isLoadingProfile = false;
  String? _error;

  AppUser? get currentUser => _currentUser;

  /// Hay una acción en curso (iniciar sesión, recuperar contraseña...).
  /// La usa la pantalla de inicio de sesión para su indicador.
  bool get isLoading => _isLoading;

  /// Se está cargando el perfil de Firestore tras autenticarse. AuthWrapper
  /// muestra la pantalla de carga solo en este caso, para no desmontar la
  /// pantalla de inicio de sesión mientras se valida la contraseña (eso hacía
  /// que los mensajes de error nunca se vieran).
  bool get isLoadingProfile => _isLoadingProfile;
  String? get error => _error;
  bool get isSignedIn => _currentUser != null;

  AuthService() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (user != null) {
      await _loadUserProfile(user);
    } else {
      _currentUser = null;
      notifyListeners();
    }
  }

  Future<void> _loadUserProfile(User user) async {
    try {
      _isLoadingProfile = true;
      notifyListeners();

      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (doc.exists) {
        _currentUser = AppUser.fromFirestore(doc);

        if (!_currentUser!.isActive) {
          await signOut();
          _error = 'Tu cuenta está desactivada. Pide a un administrador que la active.';
          return;
        }

        await _firestore.collection('users').doc(user.uid).update({
          'lastLoginAt': FieldValue.serverTimestamp(),
        });
      } else {
        await signOut();
        _error = 'Tu cuenta no tiene un perfil asignado. Contacta al administrador.';
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
      await signOut();
      _error = 'No se pudo cargar tu perfil. Revisa tu conexión e intenta de nuevo.';
    } finally {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  /// Crea un usuario nuevo (Auth + perfil en Firestore) sin cerrar la sesión
  /// del administrador.
  ///
  /// `createUserWithEmailAndPassword` inicia sesión con la cuenta recién
  /// creada, así que se usa una instancia secundaria de Firebase para que la
  /// sesión del administrador en la app principal no cambie. El perfil se
  /// escribe con la instancia principal (como administrador).
  ///
  /// No toca [isLoading] ni [error]: AuthWrapper los usa para la pantalla de
  /// carga/inicio de sesión y cambiarlos sacaría al administrador de su panel.
  ///
  /// Devuelve `null` si todo salió bien, o un mensaje de error en español.
  Future<String?> createUser(
    String email,
    String password,
    String displayName,
    UserRole role,
  ) async {
    const secondaryAppName = 'userCreation';
    User? createdUser;
    try {
      final secondaryApp = Firebase.apps.any((a) => a.name == secondaryAppName)
          ? Firebase.app(secondaryAppName)
          : await Firebase.initializeApp(
              name: secondaryAppName,
              options: Firebase.app().options,
            );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      final userCredential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      createdUser = userCredential.user!;

      final newUser = AppUser(
        uid: createdUser.uid,
        email: email.trim().toLowerCase(),
        displayName: displayName.trim(),
        role: role,
        isActive: true,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(createdUser.uid)
          .set(newUser.toFirestore());

      await secondaryAuth.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('Error creating user: ${e.code} ${e.message}');
      switch (e.code) {
        case 'email-already-in-use':
          return 'Ya existe una cuenta con ese email.';
        case 'invalid-email':
          return 'Formato de email inválido.';
        case 'weak-password':
          return 'La contraseña es muy débil (mínimo 6 caracteres).';
        case 'operation-not-allowed':
          return 'El inicio de sesión con email/contraseña no está habilitado en Firebase.';
        default:
          return 'Error creando usuario: ${e.message ?? e.code}';
      }
    } catch (e) {
      debugPrint('Error creating user: $e');
      // Si la cuenta se creó pero el perfil no se pudo guardar, se borra la
      // cuenta para no dejar un usuario sin perfil que no podría entrar.
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (deleteError) {
          debugPrint('Error deleting orphan user: $deleteError');
        }
      }
      return 'Error creando usuario: $e';
    }
  }

  Future<bool> signInWithEmailPassword(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.signInWithEmailAndPassword(
        email: email.toLowerCase(),
        password: password,
      );

      return true;
    } on FirebaseAuthException catch (e) {
      _error = _signInErrorMessage(e.code);
      debugPrint('Error signing in: ${e.code} ${e.message}');
      return false;
    } catch (e) {
      _error = 'No se pudo iniciar sesión. Intenta de nuevo.';
      debugPrint('Error signing in: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Traduce los códigos de Firebase Auth a mensajes claros en español.
  ///
  /// Con la protección contra enumeración de correos (activa por defecto en
  /// proyectos nuevos) Firebase devuelve `invalid-credential` tanto si el
  /// correo no existe como si la contraseña es incorrecta, así que ese caso
  /// cubre ambos.
  static String _signInErrorMessage(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Correo o contraseña incorrectos. Revisa tus datos e intenta de nuevo.';
      case 'wrong-password':
        return 'La contraseña es incorrecta.';
      case 'user-not-found':
        return 'No existe una cuenta con este correo. Pide a un administrador que te dé de alta.';
      case 'invalid-email':
        return 'El correo no tiene un formato válido.';
      case 'user-disabled':
        return 'Tu cuenta está desactivada. Pide a un administrador que la active.';
      case 'too-many-requests':
        return 'Demasiados intentos fallidos. Espera unos minutos o restablece tu contraseña.';
      case 'network-request-failed':
        return 'Sin conexión a internet. Revisa tu red e intenta de nuevo.';
      default:
        return 'No se pudo iniciar sesión ($code). Intenta de nuevo.';
    }
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) {
        _error = 'No hay usuario autenticado.';
        return false;
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      await user.updatePassword(newPassword);

      return true;
    } catch (e) {
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'wrong-password':
            _error = 'Contraseña actual incorrecta.';
            break;
          case 'weak-password':
            _error = 'La nueva contraseña es muy débil.';
            break;
          default:
            _error = 'Error cambiando la contraseña.';
        }
      } else {
        _error = 'Error cambiando la contraseña: $e';
      }
      debugPrint('Error changing password: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.sendPasswordResetEmail(email: email.toLowerCase());
      return true;
    } catch (e) {
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'user-not-found':
            _error = 'Email no encontrado.';
            break;
          case 'invalid-email':
            _error = 'El correo no tiene un formato válido.';
            break;
          case 'network-request-failed':
            _error = 'Sin conexión a internet. Revisa tu red e intenta de nuevo.';
            break;
          default:
            _error = 'Error enviando email de recuperación.';
        }
      } else {
        _error = 'Error enviando email de recuperación: $e';
      }
      debugPrint('Error sending password reset: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _currentUser = null;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'Error cerrando sesión: $e';
      debugPrint('Error signing out: $e');
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      final query = await _firestore.collection('users').get();
      return query.docs.map((doc) => AppUser.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint('Error getting users: $e');
      return [];
    }
  }
}
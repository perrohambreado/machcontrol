import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/screens/technician/profiletab.dart';
import 'package:machcontrol/screens/technician/technicianhometab.dart';
import 'package:machcontrol/screens/technician/technicianreportstab.dart';
import '../../services/notificationservice.dart';
import '../../services/reportservice.dart';

class TechnicianDashboard extends StatefulWidget {
  final AppUser user;

  const TechnicianDashboard({Key? key, required this.user}) : super(key: key);

  @override
  State<TechnicianDashboard> createState() => _TechnicianDashboardState();
}

class _TechnicianDashboardState extends State<TechnicianDashboard> {
  final ReportService _reportService = ReportService();

  @override
  void initState() {
    super.initState();
    // Si la app se abrió tocando una notificación, mostrar ese reporte.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().openPendingReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.home),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.doc_text),
            label: 'Reportes',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.person),
            label: 'Perfil',
          ),
        ],
      ),
      tabBuilder: (context, index) {
        switch (index) {
          case 0:
            return TechnicianHomeTab(user: widget.user);
          case 1:
            return TechnicianReportsTab(user: widget.user);
          case 2:
            return ProfileTab(user: widget.user);
          default:
            return TechnicianHomeTab(user: widget.user);
        }
      },
    );
  }
}

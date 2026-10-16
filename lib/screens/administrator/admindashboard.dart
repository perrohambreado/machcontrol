import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import '../../services/reportservice.dart';
import '../administrator/profiletab.dart';
import 'package:machcontrol/screens/administrator/adminhometab.dart';
import 'package:machcontrol/screens/administrator/adminmachinestab.dart';
import 'package:machcontrol/screens/administrator/adminreportstab.dart';
import 'package:machcontrol/screens/administrator/adminuserstab.dart';

class AdminDashboard extends StatefulWidget {
  final AppUser user;

  const AdminDashboard({Key? key, required this.user}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final ReportService _reportService = ReportService();

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.chart_bar),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.person_2),
            label: 'Usuarios',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.doc_text),
            label: 'Reportes',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.gear_alt),
            label: 'Máquinas',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.profile_circled),
            label: 'Perfil',
          ),
        ],
      ),
      tabBuilder: (context, index) {
        return CupertinoTabView(
          builder: (context) {
            // Resetear navegación al cambiar de pestaña
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }

            switch (index) {
              case 0:
                return CupertinoTabView(
                  builder: (context) => AdminHomeTab(user: widget.user),
                );
              case 1:
                return CupertinoTabView(
                  builder: (context) => AdminUsersTab(currentUser: widget.user),
                );
              case 2:
                return CupertinoTabView(
                  builder: (context) => AdminReportsTab(user: widget.user),
                );
              case 3:
                return CupertinoTabView(
                  builder: (context) => AdminMachinesTab(user: widget.user),
                );
              case 4:
                return CupertinoTabView(
                  builder: (context) => ProfileTab(user: widget.user),
                );
              default:
                return CupertinoTabView(
                  builder: (context) => AdminHomeTab(user: widget.user),
                );
            }
          },
        );
      },
    );
  }
}

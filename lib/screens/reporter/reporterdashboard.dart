import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/screens/reporter/profiletab.dart';
import 'package:machcontrol/screens/reporter/qrscannertab.dart';
import 'package:machcontrol/screens/reporter/reporterhometab.dart';
import 'package:machcontrol/screens/reporter/reporterreportstab.dart';
import '../../services/reportservice.dart';

class ReporterDashboard extends StatefulWidget {
  final AppUser user;

  const ReporterDashboard({Key? key, required this.user}) : super(key: key);

  @override
  State<ReporterDashboard> createState() => _ReporterDashboardState();
}

class _ReporterDashboardState extends State<ReporterDashboard> {
  final ReportService _reportService = ReportService();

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
            icon: Icon(CupertinoIcons.qrcode_viewfinder),
            label: 'Escanear',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.doc_text),
            label: 'Mis Reportes',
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
            return ReporterHomeTab(user: widget.user);
          case 1:
            return QRScannerTab(user: widget.user);
          case 2:
            return ReporterReportsTab(user: widget.user);
          case 3:
            return ProfileTab(user: widget.user);
          default:
            return ReporterHomeTab(user: widget.user);
        }
      },
    );
  }
}
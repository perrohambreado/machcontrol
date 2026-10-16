import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '../models/authentication.dart';
import 'authwrapper.dart';

class MachControlApp extends StatelessWidget {
  const MachControlApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AuthService(),
      child: const CupertinoApp(
        title: 'MachControl',
        theme: CupertinoThemeData(
          primaryColor: CupertinoColors.systemBlue,
          brightness: Brightness.light,
        ),
        debugShowCheckedModeBanner: false,
        home: AuthWrapper(),
      ),
    );
  }
}
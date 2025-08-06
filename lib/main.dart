import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zk_notes/pages/auth_page.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait Mode
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,   // Normal
    DeviceOrientation.portraitDown, // Upside-Down
  ]);

  // Force system bar colors for all pages
  runApp(
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: const ZKNotesApp()
    ),
  );
}

class ZKNotesApp extends StatelessWidget {
  const ZKNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZK Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const AuthPage(),
    );
  }
}

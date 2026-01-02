import 'package:flutter/material.dart';
import 'pages/home.dart';
import 'pages/upload.dart';
import 'pages/realtime_ocr.dart';
import 'pages/dashboard.dart';
import 'utils/routes.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "OCR App",
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      color: Colors.white,
      routes: {
        MyRoutes.home: (context) => HomePage(),
        MyRoutes.uploadpage: (context) => UploadPage(),
        MyRoutes.realtimeOCR: (context) => RealtimeOCRPage(),
        MyRoutes.dashboard: (context) => DashboardPage(),
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'video_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Configurar orientaciones permitidas
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video Reproductor Local',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
      ),
      home: VideoListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

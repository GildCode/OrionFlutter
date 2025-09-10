import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    // 🔹 Solo en Web necesita FirebaseOptions
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyCY4903opL7ph2dmA0DFjmHbh9kH6DYIYA",
        authDomain: "orion-d1f70.firebaseapp.com",
        projectId: "orion-d1f70",
        storageBucket: "orion-d1f70.appspot.com", // ⚠️ ojo, corrige aquí!
        messagingSenderId: "731279890904",
        appId: "1:731279890904:web:825e103a145ecf486e7aad",
        measurementId: "G-7MY67J1FCC",
      ),
    );
  } else {
    // 🔹 Android/iOS usan google-services.json o GoogleService-Info.plist
    await Firebase.initializeApp();
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Orion Flutter',
      theme: ThemeData.dark(),
      home: const LoginScreen(),
    );
  }
}

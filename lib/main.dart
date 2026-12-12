import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'inicio.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_AR');
  runApp(const ConsorcioFieldApp());
}

class ConsorcioFieldApp extends StatelessWidget {
  const ConsorcioFieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    final esquema = ColorScheme.fromSeed(
      seedColor: kAzul,
      primary: kAzul,
      secondary: kNaranja,
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'Consorcio Field',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'AR'),
      supportedLocales: const [Locale('es', 'AR'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: esquema,
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: kAzul,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
          iconTheme: IconThemeData(size: 28, color: Colors.white),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontSize: 17, color: Colors.black),
          bodyLarge: TextStyle(fontSize: 18, color: Colors.black),
          titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      home: const Inicio(),
    );
  }
}

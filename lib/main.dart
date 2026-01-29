import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'providers/movie_provider.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const RealReviewApp());
}

class RealReviewApp extends StatelessWidget {
  const RealReviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MovieProvider()),
      ],
      child: MaterialApp(
        title: 'Real Review',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF141414), // Netflix Dark
          primaryColor: Colors.red,
          colorScheme: const ColorScheme.dark(
            primary: Colors.red,
            secondary: Colors.white,
          ),
          textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
          useMaterial3: true,
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

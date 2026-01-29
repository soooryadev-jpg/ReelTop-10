import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'providers/app_provider.dart';
import 'config/theme.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const ReelTopApp());
}

class ReelTopApp extends StatelessWidget {
  const ReelTopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
      ],
      child: MaterialApp(
        title: 'ReelTop-10',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.navyGoldTheme,
        home: const HomeScreen(),
      ),
    );
  }
}

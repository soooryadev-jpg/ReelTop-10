import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoOpacityAnimation;
  
  // Flower Animations
  late AnimationController _flowerController;
  late Animation<double> _flowerOpacityAnimation;

  @override
  void initState() {
     super.initState();
     
     // 1. Flower Controller (Background) - Faster Fade In
     _flowerController = AnimationController(vsync: this, duration: const Duration(seconds: 1));
     _flowerOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
       CurvedAnimation(parent: _flowerController, curve: Curves.easeIn)
     );
     _flowerController.forward();

     // 2. Main Logo Controller (Entrance -> Hold -> Explosion)
     _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4));

     // Total 4s
     // 0.0 -> 0.4 (1.6s): Zoom In (Elastic)
     // 0.4 -> 0.6 (0.8s): Hold (Stay at 1.0)
     // 0.6 -> 1.0 (1.6s): EXPLODE (1.0 -> 20.0)
     _logoScaleAnimation = TweenSequence([
        TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.elasticOut)), weight: 40),
        TweenSequenceItem(tween: ConstantTween(1.0), weight: 20),
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 20.0).chain(CurveTween(curve: Curves.easeInExpo)), weight: 40),
     ]).animate(_controller);

     _logoOpacityAnimation = TweenSequence([
        TweenSequenceItem(tween: ConstantTween(1.0), weight: 80), // Stay visible longer
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20), // Fade out at very end
     ]).animate(_controller);

     _controller.forward();
     _navigateToHome();
  }
  
  _navigateToHome() async {
     // Wait for animation to finish (4s) + buffer
     await Future.delayed(const Duration(milliseconds: 3800));
     if (!mounted) return;
     Navigator.pushReplacement(
       context, 
       PageRouteBuilder(
         pageBuilder: (_, __, ___) => const HomeScreen(),
         transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
         transitionDuration: const Duration(milliseconds: 800)
       )
     );
  }

  @override
  void dispose() {
    _controller.dispose();
    _flowerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
           // 1. FLOWERS (Background Decoration)
           // Scatter flowers around the whitespace
           _buildFlower(top: 100, left: 50, color: Colors.pink, size: 40),
           _buildFlower(top: 150, right: 40, color: Colors.purple, size: 30),
           _buildFlower(bottom: 200, left: 80, color: Colors.orange, size: 50),
           _buildFlower(bottom: 100, right: 60, color: Colors.red, size: 35),
           _buildFlower(top: 80, right: 150, color: Colors.yellow, size: 25),
           _buildFlower(bottom: 300, left: 20, color: Colors.blue, size: 45),

           // 2. TEXT (Stable)
           Center(
             child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   const SizedBox(height: 250),
                   FadeTransition(
                     opacity: _flowerOpacityAnimation,
                     child: Column(
                       children: [
                         Text("Love u my brother", style: GoogleFonts.outfit(color: Colors.black, fontSize: 22, fontWeight: FontWeight.bold)),
                         Text("Sunil Kodaly", style: GoogleFonts.greatVibes(color: const Color(0xFFD4AF37), fontSize: 36, fontWeight: FontWeight.bold))
                       ],
                     ),
                   )
                ],
             ),
           ),

           // 3. EXPLODING LOGO (Foreground)
           Center(
             child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _logoOpacityAnimation.value,
                    child: Transform.scale(
                      scale: _logoScaleAnimation.value,
                      child: Image.asset('assets/images/logo.png', width: 150),
                    ),
                  );
                }
             ),
           ),
        ],
      ),
    );
  }
  
  Widget _buildFlower({double? top, double? bottom, double? left, double? right, required Color color, required double size}) {
     return Positioned(
       top: top, bottom: bottom, left: left, right: right,
       child: FadeTransition(
         opacity: _flowerOpacityAnimation,
         child: Icon(Icons.local_florist, color: color, size: size),
       ),
     );
  }
}

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart';

class PlayerScreen extends StatefulWidget {
  final String videoId;
  final String movieTitle;

  const PlayerScreen({super.key, required this.videoId, required this.movieTitle});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    // Enforce Landscape for Cinema Experience
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    // Hide System UI for Netflix-like immersion
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Initialize WebView
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            // BLOCK ALL REDIRECTS - Keep user in app
            // Allow only the initial load
            if (request.url.startsWith("data:")) return NavigationDecision.navigate;
            
             // Block YouTube redirects (like clicking 'Watch on YouTube')
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadHtmlString(_getHtmlContent(widget.videoId));
  }
  
  String _getHtmlContent(String videoId) {
     return '''
      <!DOCTYPE html>
      <html>
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
        <style>
          body { margin: 0; padding: 0; background-color: black; height: 100vh; display: flex; justify-content: center; align-items: center; overflow: hidden; }
          iframe { width: 100%; height: 100%; border: none; }
        </style>
      </head>
      <body>
        <iframe 
          src="https://www.youtube.com/embed/$videoId?autoplay=1&modestbranding=1&rel=0&controls=1&playsinline=1" 
          frameborder="0" 
          allow="autoplay; encrypted-media; picture-in-picture" 
          allowfullscreen
        ></iframe>
      </body>
      </html>
    ''';
  }

  @override
  void dispose() {
    // Restore Portrait and System UI
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // WEBVIEW PLAYER
          Center(
             child: WebViewWidget(controller: _controller),
          ),
          
          // BACK BUTTON (Overlay)
          Positioned(
            top: 20,
            left: 20,
            child: SafeArea(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
          
           // TITLE (Optional Overlay)
           Positioned(
              top: 30, 
              right: 30,
              child: SafeArea(
                child: Text(
                  widget.movieTitle, 
                  style: const TextStyle(
                    color: Colors.white54, 
                    fontSize: 12, 
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)]
                  )
                ),
              ),
           )
        ],
      ),
    );
  }
}

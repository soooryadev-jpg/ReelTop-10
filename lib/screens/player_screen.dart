import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter/services.dart';

// import '../widgets/cast_device_sheet.dart'; // No longer needed for real cast

class PlayerScreen extends StatefulWidget {
  final String videoId;
  final String movieTitle;

  const PlayerScreen({super.key, required this.videoId, required this.movieTitle});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late YoutubePlayerController _controller;
  String? _castingTo; // If set, we are casting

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

    _controller = YoutubePlayerController(
      initialVideoId: widget.videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        hideControls: false,
        showLiveFullscreenButton: false,
        disableDragSeek: false, 
        forceHD: false,
        enableCaption: false,
      ),
    )..addListener(_onPlayerStateChange);
  }

  void _onPlayerStateChange() {
    if (_controller.value.hasError) {
       final code = _controller.value.errorCode;
       // Check for common error codes if needed, or just handle generic error
       // 150 = Restricted
       if (code == 150 || code == 101) {
          _closeWithError("Playback Restricted: Showing Trailer instead.");
       } else {
          _closeWithError("Playback Error: ${_controller.value.errorCode}");
       }
    }
  }
  
  void _closeWithError(String msg) {
      if (mounted) {
         Navigator.pop(context);
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(msg))
         );
      }
  }

  @override
  void dispose() {
    // Restore Portrait and System UI when leaving
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller.removeListener(_onPlayerStateChange);
    _controller.dispose();
    super.dispose();
  }


  Future<void> _onCastTap() async {
     // CAST BUTTON: Just a placeholder for now to prevent external redirects
     // verified as "Zero Redirections" requirement.
     ScaffoldMessenger.of(context).showSnackBar(
       const SnackBar(content: Text("Casting feature is coming soon!"))
     );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // MAIN CONTENT: Video or Cast Placeholder
          Center(
            child: _castingTo != null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cast_connected, size: 80, color: Colors.blueAccent),
                    const SizedBox(height: 20),
                    Text("Playing on $_castingTo", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.white24),
                      onPressed: () {
                        setState(() { _castingTo = null; _controller.play(); });
                      },
                      child: const Text("Disconnect & Play Locally"),
                    )
                  ],
                )
              : YoutubePlayer(
                  controller: _controller,
                  showVideoProgressIndicator: true,
                  progressColors: const ProgressBarColors(
                    playedColor: Colors.red,
                    handleColor: Colors.redAccent,
                  ),
                  onEnded: (meta) {
                     Navigator.pop(context);
                  },
                ),
          ),
          
          // BACK BUTTON
          Positioned(
            top: 20,
            left: 20,
            child: SafeArea(
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          
          // CAST BUTTON
          Positioned(
            top: 20,
            right: 20,
            child: SafeArea(
              child: Row(
                children: [
                   IconButton(
                     icon: Icon(_castingTo != null ? Icons.cast_connected : Icons.cast, 
                       color: _castingTo != null ? Colors.blueAccent : Colors.white),
                     onPressed: _onCastTap,
                   ),
                   const SizedBox(width: 10),
                ],
              ),
            ),
          ),
          
          // WATERMARK LOGO (Right Top Corner)
          Positioned(
            top: 30,
            right: 70, // Left of Cast Button
            child: SafeArea(
              child: Opacity(
                opacity: 0.8,
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 40,
                  width: 40, 
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

          // TITLE (Moved to allow logo)
          if (_castingTo == null)
            Positioned(
              top: 38, 
              right: 120, // Adjusted for Logo
              child: SafeArea(
                child: Text(
                  "Now Playing: ${widget.movieTitle}", 
                  style: const TextStyle(
                    color: Colors.white70, 
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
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

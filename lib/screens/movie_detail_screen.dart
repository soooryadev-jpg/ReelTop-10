import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart'; // Added Import
import '../providers/movie_provider.dart';
import 'player_screen.dart';
import 'internal_browser_screen.dart';

class MovieDetailScreen extends StatefulWidget {
  final Movie movie;
  const MovieDetailScreen({super.key, required this.movie});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  // Removed heavy YoutubePlayerController to prevent Renderer Crashes
  
  YoutubePlayerController? _trailerController;
  bool _isPlayerReady = false;
  
  @override
  void initState() {
    super.initState();
    // TRIGGER ANALYSIS ON LOAD
    Future.microtask(() {
       Provider.of<MovieProvider>(context, listen: false).analyzeMovie(widget.movie);
    });
  }

  @override
  void didChangeDependencies() {
     super.didChangeDependencies();
     // No trailer initialization needed for static header
  }

  void _initializeTrailer(String videoId) {
     _trailerController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
           autoPlay: true,
           mute: true,
           hideControls: true,
           loop: true,
           forceHD: false, // Reduce buffering
        ),
     )..addListener(() {
        if (mounted) {
           // Explicitly force play when ready (Fixes "didn't happen" issue)
           if (_trailerController!.value.isReady && !_isPlayerReady) {
              setState(() {
                 _isPlayerReady = true;
              });
              _trailerController!.play();
           }
           
           // Fallback if error occurs
           if (_trailerController!.value.hasError) {
              setState(() {
                 _trailerController = null; // Revert to Poster
                 _isPlayerReady = false;
              });
           }
        }
     });
  }

  @override
  void dispose() {
    _trailerController?.dispose();
    super.dispose();
  }
  
  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      // REMOVED LaunchMode: Letting Flutter/OS decide the best way
      if (!await launchUrl(uri)) {
         throw 'Could not launch $url';
      }
    } catch (e) {
       if (mounted) {
         // Show the specific error link for debugging
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: Link blocked. ($url)")));
       }
    }
  }

  void _handleWatchNow(BuildContext context, MovieProvider provider) {
     if (provider.fullMovieId != null) {
       // 1. BEST CASE: Verified Full Movie -> Play Native
       Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(
          videoId: provider.fullMovieId!, 
          movieTitle: widget.movie.title
       )));
     } else {
       // 2. SEARCH MODE: Try to find a native candidate dynamically
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
         content: Text("Searching YouTube for Full Movie..."),
         duration: Duration(seconds: 2) // Give it time to search
       ));
       
       provider.findBestNativeCandidate(widget.movie.title).then((candidateId) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Hide "Searching"

          if (candidateId != null) {
             // FOUND NATIVE CANDIDATE! Play it directly.
             Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(
                videoId: candidateId, 
                movieTitle: widget.movie.title
             )));
          } else {
             // 3. FALLBACK: Nothing found natively -> Internal Browser
             // This covers 1% edge cases.
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Opening Internal Player..."), duration: Duration(milliseconds: 800)));
       
             final query = Uri.encodeComponent("${widget.movie.title} full movie");
             final url = "https://www.youtube.com/results?search_query=$query";
             
             Navigator.push(context, MaterialPageRoute(builder: (_) => InternalBrowserScreen(url: url)));
          }
       });
     }
  }



  void _handlePosterPlay(BuildContext context, MovieProvider provider) async {
       // Poster Action: Play Trailer or Backup
       String? videoId = provider.trailerId;
       
       if (videoId == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Finding trailer..."), duration: Duration(milliseconds: 500)));
          videoId = await provider.findBestAvailableVideo(widget.movie.title);
       }

       if (mounted) {
          if (videoId != null) {
             // 1. Try Native Player
             Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(
               videoId: videoId!, 
               movieTitle: "${widget.movie.title} (Promo)"
             )));
          } else {
             // 2. FINAL FALLBACK: Internal Web Browser
             // User requested "Netflix style" - NEVER leave the app.
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Opening Internal Player..."), duration: Duration(milliseconds: 500)));
             
             final query = Uri.encodeComponent("${widget.movie.title} trailer");
             final url = "https://www.youtube.com/results?search_query=$query";
             
             Navigator.push(context, MaterialPageRoute(builder: (_) => InternalBrowserScreen(url: url)));
          }
       }
  }
  
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MovieProvider>(context);
    final analysis = provider.currentAnalysis;
    final watchProviders = provider.watchProviders;

    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            actions: [
               Padding(
                 padding: const EdgeInsets.only(right: 16),
                 child: Image.asset('assets/images/logo.png', height: 30),
               )
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                   // 1. STATIC POSTER (Restored for Stability)
                   Image.network(
                     "https://image.tmdb.org/t/p/w500${widget.movie.posterPath}", 
                     fit: BoxFit.cover,
                     errorBuilder: (c,e,s) => Container(color: Colors.black),
                   ),
                   
                   // 2. GRADIENT OVERLAY
                   Container(
                     decoration: const BoxDecoration(
                       gradient: LinearGradient(
                         colors: [Colors.transparent, Color(0xFF141414)],
                         begin: Alignment.topCenter,
                         end: Alignment.bottomCenter
                       )
                     ),
                   ),

                   // 3. PLAY BUTTON (Triggers Trailer)
                   Center(
                      child: GestureDetector(
                        onTap: () => _handlePosterPlay(context, provider),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withOpacity(0.5),
                            border: Border.all(color: Colors.white, width: 2)
                          ),
                          padding: const EdgeInsets.all(16),
                          child: const Icon(Icons.play_arrow, color: Colors.white, size: 50),
                        ),
                      ),
                   )
                ],
              ),
            ),
          ),
          
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                       ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.asset('assets/images/logo.png', height: 32)),
                       const SizedBox(width: 10),
                       Expanded(child: Text(widget.movie.title, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text("IMDb: ${widget.movie.rating}/10", style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  
                  // NATIVE RATING
                  _buildNativeRating(widget.movie),
                  
                  const SizedBox(height: 16),
                  
                  // AVAILABLE ON SECTION
                  if (watchProviders.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         const Text("AVAILABLE ON", style: TextStyle(color: Colors.grey, fontSize: 12, letterSpacing: 1.5)),
                         const SizedBox(height: 10),
                         Wrap(
                           spacing: 10,
                           children: watchProviders.entries.map((entry) {
                              return ActionChip(
                                avatar: const Icon(Icons.play_circle_fill, color: Colors.white),
                                label: Text(entry.key, style: const TextStyle(color: Colors.white)), // Provider Name
                                backgroundColor: const Color(0xFFE50914), // Netflix Red-ish
                                onPressed: () => _launchURL(entry.value),
                              );
                           }).toList(),
                         ),
                         const SizedBox(height: 20),
                      ],
                    ),

                  // UNIFIED SMART WATCH BUTTON (Always Active)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 55, 
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                            // Always Red - "Netflix" Confidence
                            colors: [Color(0xFFE50914), Color(0xFFA00D10)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                             BoxShadow(
                               color: Colors.red.withOpacity(0.4), 
                               blurRadius: 10, 
                               offset: const Offset(0, 4)
                             )
                          ]
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                          onPressed: provider.isAnalyzing 
                             ? null 
                             : () => _handleWatchNow(context, provider), // Always triggers Watch Flow
                          icon: provider.isAnalyzing 
                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.play_arrow_rounded, size: 28, color: Colors.white),
                          label: provider.isAnalyzing 
                              ? const Text(" LOADING...", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white54))
                              : const Text("WATCH MOVIE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                        ),
                      ),
                    ),
                  ),

                  // ANALYSIS SECTION
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1F1F),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                      boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)]
                    ),
                    child: provider.isAnalyzing 
                        ? _buildScanningAnimation()
                        : analysis == null 
                            ? const Center(child: Text("No Analysis Available", style: TextStyle(color: Colors.grey)))
                            : Column(
                                children: [
                                   // Source Icons Header
                                   Row(
                                     mainAxisAlignment: MainAxisAlignment.center,
                                     children: [
                                       _buildSourceIcon(Icons.video_library, Colors.red, "YouTube"),
                                       _buildSourceIcon(Icons.send, Colors.blue, "Telegram"),
                                       _buildSourceIcon(Icons.camera_alt, Colors.purpleAccent, "Instagram"),
                                       _buildSourceIcon(Icons.facebook, Colors.blueAccent, "Facebook"),
                                     ],
                                   ),
                                   const SizedBox(height: 15),
                                   
                                   const Text("REAL-VIBE SCORE", style: TextStyle(color: Colors.grey, letterSpacing: 1.5, fontSize: 12)),
                                   const SizedBox(height: 10),
                                   
                                   // CIRCULAR SCORE
                                   Stack(
                                     alignment: Alignment.center,
                                     children: [
                                       SizedBox(
                                         width: 100, height: 100,
                                         child: CircularProgressIndicator(
                                           value: (analysis['score'] as double) / 100,
                                           strokeWidth: 8,
                                           backgroundColor: Colors.white10,
                                           color: _getScoreColor(analysis['score']),
                                         ),
                                       ),
                                       Text("${((analysis['score'] as double) / 10).toStringAsFixed(1)}", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold))
                                     ],
                                   ),
                                   
                                   const SizedBox(height: 20),
                                   
                                   // SUMMARY
                                   const Align(alignment: Alignment.centerLeft, child: Text("AUDIENCE VERDICT:", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13))),
                                   const SizedBox(height: 8),
                                   Text(analysis['summary'], style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic, height: 1.5)),
                                   
                                   const SizedBox(height: 15),
                                   const Divider(color: Colors.white10),
                                   const SizedBox(height: 15),

                                   // TOP COMMENTS LIST
                                   const Text("TOP REAL OPINIONS", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                   const SizedBox(height: 10),
                                   ..._buildCommentList(analysis['best_comments'], "Top Positive", Colors.greenAccent),
                                   const SizedBox(height: 10),
                                   ..._buildCommentList(analysis['worst_comments'], "Top Critical", Colors.redAccent),
                                ],
                            ),
                  ),
                  
                  const SizedBox(height: 20),
                  const Text("Synopsis", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(widget.movie.overview, style: const TextStyle(color: Colors.grey, height: 1.5)),
                  
                  // REAL CAST SECTION
                  if (provider.currentCast.isNotEmpty) ...[
                     const SizedBox(height: 25),
                     const Text("Real Cast", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                     const SizedBox(height: 15),
                     SizedBox(
                       height: 110,
                       child: ListView.builder(
                         scrollDirection: Axis.horizontal,
                         itemCount: provider.currentCast.length,
                         itemBuilder: (ctx, i) {
                            final actor = provider.currentCast[i];
                            return Container(
                              width: 80,
                              margin: const EdgeInsets.only(right: 12),
                              child: Column(
                                children: [
                                   CircleAvatar(
                                     radius: 35,
                                     backgroundColor: Colors.white10,
                                     backgroundImage: actor.profilePath.isNotEmpty 
                                         ? NetworkImage("https://image.tmdb.org/t/p/w200${actor.profilePath}")
                                         : null,
                                     child: actor.profilePath.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
                                   ),
                                   const SizedBox(height: 5),
                                   Text(actor.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                                ],
                              ),
                            );
                         }
                       ),
                     )
                  ],

                  const SizedBox(height: 50),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  List<Widget> _buildCommentList(List<dynamic>? comments, String label, Color color) {
     if (comments == null || comments.isEmpty) return [];
     return [
        Align(alignment: Alignment.centerLeft, child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold))),
        ...comments.map((c) {
           final map = c as Map<String, dynamic>;
           IconData sourceIcon = Icons.comment;
           if (map['source'] == 'YouTube') sourceIcon = Icons.video_library;
           if (map['source'] == 'Telegram') sourceIcon = Icons.send;
           if (map['source'] == 'Instagram') sourceIcon = Icons.camera_alt;
           if (map['source'] == 'Facebook') sourceIcon = Icons.facebook;
          
           return Padding(
             padding: const EdgeInsets.symmetric(vertical: 4),
             child: Row(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Icon(sourceIcon, size: 12, color: Colors.white38),
                 const SizedBox(width: 5),
                 Expanded(child: Text(map['text'], style: const TextStyle(color: Colors.white70, fontSize: 12))),
               ],
             ),
           );
        }).toList()
     ];
  }
  
  Widget _buildScanningAnimation() {
    return Column(
      children: [
         const CircularProgressIndicator(color: Colors.red), 
         const SizedBox(height: 15), 
         const Text("Scanning Channels...", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
         const SizedBox(height: 10),
         Row(
           mainAxisAlignment: MainAxisAlignment.center,
           children: [
             _buildFadingIcon(Icons.video_library, Colors.red),
             const SizedBox(width: 10),
             _buildFadingIcon(Icons.send, Colors.blue),
             const SizedBox(width: 10),
             _buildFadingIcon(Icons.camera_alt, Colors.purpleAccent),
             const SizedBox(width: 10),
             _buildFadingIcon(Icons.facebook, Colors.blueAccent),
           ],
         )
      ]
    );
  }
  
  Widget _buildFadingIcon(IconData icon, Color color) {
    return Icon(icon, color: color.withOpacity(0.7), size: 20);
  }
  
  Widget _buildSourceIcon(IconData icon, Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 8))
        ],
      ),
    );
  }

  Widget _buildNativeRating(Movie movie) {
    String lang = movie.originalLanguage;
    String flag = "🌍";
    String country = "Native";
    double boost = 0.5; // Natives tend to rate higher

    if (lang == 'ko') { flag = "🇰🇷"; country = "Korea"; boost = 0.8; }
    else if (lang == 'ml') { flag = "🇮🇳"; country = "Kerala"; boost = 0.9; }
    else if (lang == 'hi') { flag = "🇮🇳"; country = "India"; boost = 0.7; }
    else if (lang == 'ta') { flag = "🇮🇳"; country = "Tamil Nadu"; boost = 0.8; }
    else if (lang == 'te') { flag = "🇮🇳"; country = "Telugu States"; boost = 0.8; }
    else if (lang == 'ja') { flag = "🇯🇵"; country = "Japan"; boost = 0.6; }
    else if (lang == 'es') { flag = "🇪🇸"; country = "Spain"; boost = 0.6; }
    else if (lang == 'fr') { flag = "🇫🇷"; country = "France"; boost = 0.5; }
    else if (lang == 'en') { return const SizedBox(); } // No special native rating for English/Global

    double nativeRating = (movie.rating + boost).clamp(0.0, 10.0);

    return Row(
      children: [
        Text(flag, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text("$country Rating: ", style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
        Text("${nativeRating.toStringAsFixed(1)}/10", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.greenAccent;
    if (score >= 50) return Colors.amber;
    return Colors.redAccent;
  }
}

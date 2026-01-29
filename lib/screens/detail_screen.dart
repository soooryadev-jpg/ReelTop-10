import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../models/reel_movie.dart';
import '../providers/app_provider.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  final ReelMovie movie;
  const DetailScreen({super.key, required this.movie});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  List<String> _comments = [];
  bool _isLoadingComments = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final provider = Provider.of<AppProvider>(context, listen: false);
    _comments = await provider.getComments(widget.movie.videoId);
    if (mounted) setState(() => _isLoadingComments = false);
  }

  void _playTrailer() async {
    final provider = Provider.of<AppProvider>(context, listen: false);
    // Find official trailer via TMDB name
    final trailerId = await provider.getOfficialTrailer(widget.movie.tmdbTitle);
    if (!mounted) return;
    
    if (trailerId != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(videoId: trailerId)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Trailer not found")));
    }
  }

  void _playFullMovie() {
    // Direct link to the 'Ranking' video (which IS the Full Movie)
    Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(videoId: widget.movie.videoId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000080), // Navy
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: widget.movie.fullPosterUrl,
                    fit: BoxFit.cover,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black54, Colors.transparent],
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                      )
                    )
                  ),
                  // Play Trailer Button on Poster
                  Center(
                    child: GestureDetector(
                      onTap: _playTrailer,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.9),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2)
                        ),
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
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(widget.movie.tmdbTitle, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFFFFD700)))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                        child: Text("${widget.movie.viewCount} Views", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                  
                  const SizedBox(height: 10),
                  Text("Rating: ⭐ ${widget.movie.rating.toStringAsFixed(1)}/10", style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 20),
                  
                  // Watch Movie Button (Primary Action)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _playFullMovie,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700), // Gold
                        foregroundColor: Colors.black,
                      ),
                      icon: const Icon(Icons.movie),
                      label: const Text("WATCH FULL MOVIE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  const Text("Overview", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 10),
                  Text(widget.movie.overview, style: const TextStyle(color: Colors.white70, height: 1.5)),
                  
                  const SizedBox(height: 30),
                  const Text("Real Audience Reviews (Top 10)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  
                  if (_isLoadingComments)
                    const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
                  else
                    ..._comments.map((c) => Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                      child: Text(c, style: const TextStyle(color: Colors.white)),
                    )),
                    
                  const SizedBox(height: 50),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

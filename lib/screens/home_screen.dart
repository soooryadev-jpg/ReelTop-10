import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/app_provider.dart';
import '../models/reel_movie.dart';
import 'detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("ReelTop-10"),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: _buildSelector(provider),
        ),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(provider),
                const SizedBox(height: 20),
                ...provider.movies.map((m) => _buildMovieCard(context, m)),
              ],
            ),
    );
  }

  Widget _buildSelector(AppProvider provider) {
    final langs = ['Malayalam', 'Tamil', 'Hindi', 'English', 'Telugu', 'Kannada'];
    final genres = ['All', 'Action', 'Comedy', 'Drama', 'Animation', '18+'];

    return SizedBox(
      height: 90,
      child: Column(
        children: [
          // Language
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: langs.map((l) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(l),
                  selected: provider.selectedLang == l,
                  onSelected: (v) => v ? provider.setLanguage(l) : null,
                  selectedColor: const Color(0xFFFFD700),
                  labelStyle: TextStyle(color: provider.selectedLang == l ? Colors.black : Colors.white),
                ),
              )).toList(),
            ),
          ),
          // Genre
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: genres.map((g) {
                final isAdult = g == '18+';
                final isSelected = provider.selectedGenre == g || (isAdult && provider.isAdultMode);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(g),
                    selected: isSelected,
                    onSelected: (v) => v ? provider.setGenre(g) : null,
                    selectedColor: isAdult ? Colors.red : const Color(0xFFFFD700),
                    backgroundColor: isAdult ? Colors.red.withOpacity(0.2) : null,
                    labelStyle: TextStyle(
                      color: isSelected ? (isAdult ? Colors.white : Colors.black) : (isAdult ? Colors.red : Colors.white),
                      fontWeight: isAdult ? FontWeight.bold : FontWeight.normal
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildHeader(AppProvider provider) {
    String title = "${provider.selectedLang} Top 10";
    if (provider.isAdultMode) title += " (18+)";
    else if (provider.selectedGenre.isNotEmpty) title += " (${provider.selectedGenre})";
    
    return Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFFFD700)));
  }

  Widget _buildMovieCard(BuildContext context, ReelMovie movie) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(movie: movie))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        height: 200,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A2A),
          borderRadius: BorderRadius.circular(12),
          image: DecorationImage(
            image: CachedNetworkImageProvider(movie.fullBackdropUrl),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.6), BlendMode.darken)
          )
        ),
        child: Row(
          children: [
            // Poster
            ClipRRect(
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
              child: CachedNetworkImage(
                imageUrl: movie.fullPosterUrl, 
                width: 130, 
                height: double.infinity, 
                fit: BoxFit.cover
              ),
            ),
            
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(movie.tmdbTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 5),
                    Text(movie.channelTitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.visibility, color: Colors.red, size: 16),
                        const SizedBox(width: 5),
                        Text(movie.viewCount, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFFFFD700), borderRadius: BorderRadius.circular(20)),
                      child: const Text("WATCH NOW", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
                    )
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

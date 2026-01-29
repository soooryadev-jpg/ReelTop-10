import 'package:flutter/material.dart';
import '../models/reel_movie.dart';
import '../services/youtube_service.dart';
import '../services/tmdb_service.dart';

class AppProvider extends ChangeNotifier {
  final YouTubeService _yt = YouTubeService();
  final TmdbService _tmdb = TmdbService();

  List<ReelMovie> _movies = [];
  bool _isLoading = true;
  
  // State
  String _selectedLang = 'Malayalam'; // Default
  String _selectedGenre = '';
  bool _isAdultMode = false;

  // Getters
  List<ReelMovie> get movies => _movies;
  bool get isLoading => _isLoading;
  String get selectedLang => _selectedLang;
  String get selectedGenre => _selectedGenre;
  bool get isAdultMode => _isAdultMode;

  AppProvider() {
    loadContent();
  }

  void setLanguage(String lang) {
    _selectedLang = lang;
    loadContent();
  }

  void setGenre(String genre) {
    if (genre == '18+') {
      _isAdultMode = true;
      _selectedGenre = '18+';
    } else {
      _isAdultMode = false;
      _selectedGenre = genre == 'All' ? '' : genre;
    }
    loadContent();
  }

  Future<void> loadContent() async {
    _isLoading = true;
    _movies = [];
    notifyListeners();

    try {
      // 1. Get Ranking from YouTube (The "Viral" Source)
      final ytItems = await _yt.searchTopMovies(
        _selectedLang, 
        isAdult: _isAdultMode, 
        genre: _selectedGenre
      );

      // 2. Enrich with TMDB Metadata
      List<ReelMovie> loadedMovies = [];
      
      for (var item in ytItems) {
        final ytId = item['id']['videoId'];
        final ytTitle = item['snippet']['title'];
        final channelTitle = item['snippet']['channelTitle'];
        
        // Get Views
        final views = await _yt.getVideoStats(ytId);
        
        // Match with TMDB
        final tmdbData = await _tmdb.findMovieMetadata(ytTitle, _selectedLang);
        
        loadedMovies.add(ReelMovie(
          videoId: ytId,
          ytTitle: ytTitle,
          viewCount: views,
          channelTitle: channelTitle,
          tmdbTitle: tmdbData['title'] ?? ytTitle, // Fallback to YT title
          posterPath: tmdbData['poster_path'] ?? "",
          backdropPath: tmdbData['backdrop_path'] ?? "",
          overview: tmdbData['overview'] ?? "No description available.",
          rating: (tmdbData['vote_average'] ?? 0.0).toDouble(),
          releaseDate: tmdbData['release_date'] ?? "",
          isAdult: _isAdultMode
        ));
      }
      
      _movies = loadedMovies;

    } catch (e) {
      print("Provider Error: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  // Helpers
  Future<List<String>> getComments(String videoId) async {
    return await _yt.getTopComments(videoId);
  }
  
  Future<String?> getOfficialTrailer(String tmdbTitle) async {
    // Search TMDB ID again to get video - simplified flow for now
    // In a real app we'd store the ID, but for this 'search-first' approach:
    final data = await _tmdb.findMovieMetadata(tmdbTitle, 'en');
    if (data['id'] != null) {
      return await _tmdb.getOfficialTrailer(data['id']);
    }
    return null;
  }
}

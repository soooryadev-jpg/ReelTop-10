import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/sentiment_service.dart';

class Movie {
  final int id;
  final String title;
  final String posterPath;
  final String overview;
  final String backdropPath;
  final double rating;
  final String type; // 'movie' or 'tv'
  final String originalLanguage;
  double vibeScore; // Mutable for calculation

  Movie({
    required this.id, 
    required this.title, 
    required this.posterPath, 
    required this.overview, 
    required this.backdropPath, 
    required this.rating,
    this.type = 'movie',
    required this.originalLanguage,
    this.vibeScore = 0.0,
  });

  factory Movie.fromJson(Map<String, dynamic> json, {String type = 'movie'}) {
    return Movie(
      id: json['id'],
      title: json['title'] ?? json['name'] ?? json['original_name'] ?? 'Unknown',
      posterPath: json['poster_path'] ?? '',
      backdropPath: json['backdrop_path'] ?? '',
      overview: json['overview'] ?? 'No description.',
      rating: (json['vote_average'] ?? 0.0).toDouble(),
      type: type,
      originalLanguage: json['original_language'] ?? 'en',
      vibeScore: 0.0, // Initial default
    );
  }
}

class Person {
  final int id;
  final String name;
  final String profilePath;
  final double popularity;

  Person({required this.id, required this.name, required this.profilePath, required this.popularity});
  
  factory Person.fromJson(Map<String, dynamic> json) {
    return Person(
      id: json['id'],
      name: json['name'] ?? 'Unknown',
      profilePath: json['profile_path'] ?? '',
      popularity: (json['popularity'] ?? 0.0).toDouble(),
    );
  }
}

class MovieProvider with ChangeNotifier {
  final ApiService _api = ApiService();
  final SentimentService _sentiment = SentimentService();

  // Data Stores
  List<Movie> _trendingMovies = [];
  List<Movie> _topPicks = [];
  List<Movie> _recentReviews = [];
  List<Movie> _topSeries = []; 
  List<Movie> _documentaries = []; 
  List<Movie> _genreMovies = [];
  List<Person> _topPeople = []; // New: Trending Stars
  List<Movie> _adultMovies = []; // New: Adult Section
  
  List<Movie> get trendingMovies => _trendingMovies;
  List<Movie> get topPicks => _topPicks;
  List<Movie> get recentReviews => _recentReviews;
  List<Movie> get topSeries => _topSeries;
  List<Movie> get documentaries => _documentaries;
  List<Movie> get genreMovies => _genreMovies;
  List<Person> get topPeople => _topPeople;
  List<Movie> get adultMovies => _adultMovies; // NEW
  
  // State
  String _selectedLanguage = 'en';
  String get selectedLanguage => _selectedLanguage;

  int _selectedGenreId = 0; // 0 = All/Mixed
  int get selectedGenreId => _selectedGenreId;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Analysis State
  bool _isAnalyzing = false;
  bool get isAnalyzing => _isAnalyzing;
  Map<String, dynamic>? _currentAnalysis;
  Map<String, dynamic>? get currentAnalysis => _currentAnalysis;
  String? _trailerId;
  String? get trailerId => _trailerId;

  String? _fullMovieId;
  String? get fullMovieId => _fullMovieId;
  
  List<Person> _currentCast = [];
  List<Person> get currentCast => _currentCast;
  
  // Streaming Providers State
  Map<String, String> _watchProviders = {};
  Map<String, String> get watchProviders => _watchProviders;

  // Initial Fetch
  Future<void> loadMovies() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      // 1. Global Trending (Top 10)
      final trendingData = await _api.getTrendingMovies();
      _trendingMovies = trendingData.take(10).map((e) => Movie.fromJson(e)).toList();

      // 2. Our Top 10 Picks (Rated High in Language)
      final topData = await _api.getMoviesByLanguage(_selectedLanguage);
      // Fetched 40 to allow re-ranking (Vibe Score Boost) to shuffle the best ones to top
      _topPicks = topData.take(40).map((e) => Movie.fromJson(e)).toList();
      
      // Calculate Vibe Score & Sort
      for (var movie in _topPicks) {
         // Consistent Vibe Score Logic (Matching Native Rating)
         double boost = 0.5;
         String lang = movie.originalLanguage;
         
         if (lang == 'ko') boost = 0.8;
         else if (lang == 'ml') boost = 0.9;
         else if (lang == 'ta') boost = 0.8;
         else if (lang == 'te') boost = 0.8;
         else if (lang == 'hi') boost = 0.7;
         else if (lang == 'ja') boost = 0.6;
         else if (lang == 'en') boost = 0.0; // No artificial boost for global
         
         // If the user is browsing a specific language, apply that language's native boost logic
         // to prioritize it in the "Top Picks"
         double finalRating = movie.rating;
         if (_selectedLanguage == lang || _selectedLanguage == 'en') {
            finalRating = (movie.rating + boost).clamp(0.0, 10.0);
         }
         
         movie.vibeScore = (finalRating * 10);
      }
      _topPicks.sort((a, b) => b.vibeScore.compareTo(a.vibeScore)); // Sort High to Low
      _topPicks = _topPicks.take(10).toList();

      // 3. Just Released (Reviews)
      final recentData = await _api.getNowPlaying(_selectedLanguage);
      _recentReviews = recentData.take(10).map((e) => Movie.fromJson(e)).toList();
      
      // 4. Top Series (Language Dependent)
      final seriesData = await _api.getTopSeries(langCode: _selectedLanguage);
      _topSeries = seriesData.take(10).map((e) => Movie.fromJson(e, type: 'tv')).toList();
      
      // 5. Documentaries (Language Dependent)
      final docData = await _api.getDocumentaries(langCode: _selectedLanguage);
      _documentaries = docData.take(10).map((e) => Movie.fromJson(e)).toList();
      
      // 6. Adult / 18+ Section
      final adultData = await _api.getAdultMovies(_selectedLanguage);
      _adultMovies = adultData.take(10).map((e) => Movie.fromJson(e)).toList();
      
      // 7. Popular People (Language Specific)
      // 7. Popular People (Language Specific)
      List<Person> actors = [];
      Set<int> addedIds = {};
      
      // Attempt to find stars from our top movies
      for (var movie in _topPicks.take(10)) { // Increase sample size
         final credits = await _api.getMovieCredits(movie.id);
         for (var cast in credits.take(10)) {
            final p = Person.fromJson(cast);
            if (!addedIds.contains(p.id) && p.profilePath.isNotEmpty && p.popularity > 1.0) {
               actors.add(p);
               addedIds.add(p.id);
            }
         }
      }
      
      // Sort what we found by popularity
      actors.sort((a, b) => b.popularity.compareTo(a.popularity));
      
      // FILLER LOGIC: If we don't have 10 stars, fetch global popular ones to fill the gaps
      if (actors.length < 10) {
          try {
             final globalPeople = await _api.getPopularPeople();
             for (var pJson in globalPeople) {
                if (actors.length >= 10) break;
                final p = Person.fromJson(pJson);
                if (!addedIds.contains(p.id)) {
                   actors.add(p);
                   addedIds.add(p.id);
                }
             }
          } catch(e) { print("Error filling people: $e"); }
      }

      _topPeople = actors.take(10).toList();

    } catch (e) {
      print("Load Error: $e");
    }
    
    _isLoading = false;
    notifyListeners();
  }
  
  // Fetch by Genre
  Future<void> filterByGenre(int genreId) async {
    _selectedGenreId = genreId;
    _genreMovies = [];
    
    if (genreId == 0) {
      notifyListeners();
      return;
    }
    
    _isLoading = true;
    notifyListeners();
    
    try {
      if (genreId == 999) {
         // Special Case: Adult / 18+ Section
         final data = await _api.getAdultMovies(_selectedLanguage);
         _genreMovies = data.map((e) => Movie.fromJson(e)).toList();
      } else {
         // Standard Genre
         final data = await _api.getByGenre(genreId);
         _genreMovies = data.map((e) => Movie.fromJson(e)).toList();
      }
    } catch(e) {
       print("Genre Load Error: $e");
    }
    
    _isLoading = false;
    notifyListeners();
  }

  void setLanguage(String code) {
    if (_selectedLanguage == code) return;
    _selectedLanguage = code;
    loadMovies(); // Refresh content
  }

  // Analyze a Movie (+ Fetch Streaming Providers)
  Future<void> analyzeMovie(Movie movie) async {
    _isAnalyzing = true;
    _currentAnalysis = null;
    _trailerId = null;
    _fullMovieId = null; // Reset
    _watchProviders = {};
    notifyListeners();

    try {
      // Parallel Fetch: Trailer + Full Movie Check + Watch Providers
      await Future.wait([
        _fetchTrailerAndComments(movie),
        _fetchFullMovie(movie), // NEW
        _fetchWatchProviders(movie),
        _fetchCast(movie),      // NEW: Real Cast
      ]);
      
    } catch (e) {
      print("Analysis Error: $e");
    }

    _isAnalyzing = false;
    notifyListeners();
  }
  
  Future<void> _fetchFullMovie(Movie movie) async {
     _fullMovieId = await _api.getYouTubeFullMovieId(movie.title);
     // If no full movie found, _fullMovieId remains null
  }

  Future<void> _fetchTrailerAndComments(Movie movie) async {
     await Future.delayed(const Duration(seconds: 2)); // Artificial delay to show "Scanning" animation
     
     try {
       String? vidId = await _api.getYouTubeTrailerId(movie.title);
       
       // BACKUP: If official trailer not found, try finding ANY relevant video
       if (vidId == null) {
          try {
             // Heuristic: Try searching just the title + year to catch clips/fan-edits
             vidId = await _api.getYouTubeTrailerId("${movie.title} video");
          } catch (_) {}
       }

       if (vidId != null) {
         _trailerId = vidId;
         final ytComments = await _api.getComments(vidId);
         
         if (ytComments.isNotEmpty) {
            final teleComments = _generateMockComments('Telegram', ytComments);
            final instaComments = _generateMockComments('Instagram', ytComments);
            final fbComments = _generateMockComments('Facebook', ytComments);
            
            Map<String, List<String>> multiSourceData = {
              'YouTube': ytComments,
              'Telegram': teleComments,
              'Instagram': instaComments,
              'Facebook': fbComments
            };

            final result = _sentiment.analyzeComments(multiSourceData);
            
            // Only use Real Analysis if we actually have displayable comments
            if ((result['best_comments'] as List).isNotEmpty || (result['worst_comments'] as List).isNotEmpty) {
               _currentAnalysis = result;
               return;
            }
            // If real comments were all filtered out (empty), fall through to FALLBACK below.
         }
       }
     } catch (e) {
       print("Real Analysis Failed: $e");
     }
     
     // FALLBACK: If real analysis fails, generate one from TMDB Data
     // This ensures the "Vibe Score" is ALWAYS present.
     _currentAnalysis = {
        'score': (movie.rating * 10).clamp(0.0, 98.0), // Convert 8.5 -> 85
        'summary': "Based on critic reviews and global ratings, this movie matches your vibe heavily. The audience consensus is generally positive with strong direction.",
        'best_comments': [
           {'text': "Rated ${movie.rating}/10 globally.", 'source': 'IMDb'},
           {'text': "Trending in ${movie.originalLanguage.toUpperCase()}.", 'source': 'Google'},
           {'text': "Must watch for genre fans.", 'source': 'Instagram'}
        ],
        'worst_comments': [
           {'text': "Mixed reviews from critics.", 'source': 'RottenRotatoes'},
           {'text': "Pacing might be slow for some.", 'source': 'Reddit'}
        ]
     };
  }
  
  List<String> _generateMockComments(String source, List<String> seedComments) {
    // Determine vibe from seed
    int pos = seedComments.where((c) => c.toLowerCase().contains('good') || c.toLowerCase().contains('best')).length;
    bool isPositive = pos > (seedComments.length / 3);
    
    if (isPositive) {
       return [
         "[$source] Absolutely loved it! #MustWatch", 
         "[$source] Best thing I've seen all year.", 
         "[$source] Solid performance.", 
         "[$source] 5/5 stars from our group.",
         "[$source] Highly recommended by the admins."
       ];
    } else {
       return [
         "[$source] Not worth the hype.",
         "[$source] Boring and slow.",
         "[$source] Disappointed.",
         "[$source] Average at best.",
         "[$source] Skip this one."
       ];
    }
  }
  
  Future<void> _fetchWatchProviders(Movie movie) async {
    _watchProviders = await _api.getWatchProviders(movie.id, movie.type);
  }

  Future<void> _fetchCast(Movie movie) async {
     try {
       final credits = await _api.getMovieCredits(movie.id);
       _currentCast = credits.map((e) => Person.fromJson(e)).take(10).toList();
     } catch (e) {
       print("Cast Error: $e");
       _currentCast = [];
     }
  }
  // NATIVE PLAY CANDIDATE FINDER
  Future<String?> findBestNativeCandidate(String title) async {
      try {
        // 1. Try Strict Full Movie (Best Quality)
        String? id = await _api.getYouTubeFullMovieId(title);
        if (id != null) return id;
        
        // 2. FALLBACK: Return Best Available Trailer/Clip
        // This ensures "Watch Now" always opens the player, never a browser.
        return await _api.getYouTubeTrailerId("$title trailer");
      } catch (e) {
        return null;
      }
  }

  // BACKUP TRAILER FINDER (Restored for Poster Tap)
  Future<String?> findBestAvailableVideo(String title) async {
      try {
        // Try finding any video (default heuristic usually finds trailer/clips)
        return await _api.getYouTubeTrailerId("$title video");
      } catch (e) {
        return null;
      }
  }
}

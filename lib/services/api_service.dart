import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String _tmdbApiKey = 'c58cfa7df3f56c79136d86a8f505f7b6';
  static const String _youtubeApiKey = 'AIzaSyCX6iHLdn_wC8t_dzYmrtt9U34KGIi3tC0';
  
  static const String _tmdbBaseUrl = 'https://api.themoviedb.org/3';
  static const String _ytBaseUrl = 'https://www.googleapis.com/youtube/v3';

  // --- TMDB METHODS ---

  // 1. Trending Movies
  Future<List<dynamic>> getTrendingMovies() async {
    final url = Uri.parse('$_tmdbBaseUrl/trending/movie/week?api_key=$_tmdbApiKey');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching trending: $e"); }
    return [];
  }

  // 2. Movies by Language (Top Picks)
  Future<List<dynamic>> getMoviesByLanguage(String langCode) async {
    final url = Uri.parse('$_tmdbBaseUrl/discover/movie?api_key=$_tmdbApiKey&with_original_language=$langCode&sort_by=vote_average.desc&vote_count.gte=50');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching lang=$langCode: $e"); }
    return [];
  }

  // 3. Just Released Movies (Reviews)
  Future<List<dynamic>> getNowPlaying(String langCode) async {
    final url = Uri.parse('$_tmdbBaseUrl/discover/movie?api_key=$_tmdbApiKey&with_original_language=$langCode&sort_by=release_date.desc&release_date.lte=${DateTime.now().toIso8601String().split('T')[0]}');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching latest lang=$langCode: $e"); }
    return [];
  }

  // 4. Top Series (Trending TV) with Language
  Future<List<dynamic>> getMovieCredits(int movieId) async {
    final url = Uri.parse('$_tmdbBaseUrl/movie/$movieId/credits?api_key=$_tmdbApiKey');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body)['cast'];
      }
    } catch (e) {
      print("Error fetching credits: $e");
    }
    return [];
  }

  Future<List<dynamic>> getTopSeries({String? langCode}) async {
    String urlStr = '$_tmdbBaseUrl/trending/tv/week?api_key=$_tmdbApiKey';
    if (langCode != null) {
      // For trending, we can't easily filter by language in the same way, 
      // but 'discover' gives better control for language specific "top" series.
      // Let's use discover for language specific to get relevant results.
      urlStr = '$_tmdbBaseUrl/discover/tv?api_key=$_tmdbApiKey&with_original_language=$langCode&sort_by=vote_count.desc';
    }
    
    try {
      final response = await http.get(Uri.parse(urlStr));
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching series: $e"); }
    return [];
  }

  // 5. Documentaries (Genre ID 99) with Language
  Future<List<dynamic>> getDocumentaries({String? langCode}) async {
    String urlStr = '$_tmdbBaseUrl/discover/movie?api_key=$_tmdbApiKey&with_genres=99&sort_by=popularity.desc';
    if (langCode != null) {
      urlStr += '&with_original_language=$langCode';
    }
    
    try {
      final response = await http.get(Uri.parse(urlStr));
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching documentaries: $e"); }
    return [];
  }
  
  // 6. Popular People
  Future<List<dynamic>> getPopularPeople() async {
    final url = Uri.parse('$_tmdbBaseUrl/person/popular?api_key=$_tmdbApiKey');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching people: $e"); }
    return [];
  }

  // 6. Access Content by Genre
  Future<List<dynamic>> getByGenre(int genreId, {String type = 'movie'}) async {
    final url = Uri.parse('$_tmdbBaseUrl/discover/$type?api_key=$_tmdbApiKey&with_genres=$genreId&sort_by=popularity.desc');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body)['results'];
      }
    } catch (e) { print("Error fetching genre $genreId: $e"); }
    return [];
  }

  // 7. Get Watch Providers (Streaming)
  Future<Map<String, String>> getWatchProviders(int id, String type) async {
    final url = Uri.parse('$_tmdbBaseUrl/$type/$id/watch/providers?api_key=$_tmdbApiKey');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Default to IN (India) or US as fallback
        final results = data['results'];
        if (results != null) {
          final region = results['IN'] ?? results['US'];
          if (region != null && region['flatrate'] != null) {
             Map<String, String> providers = {};
             for (var p in region['flatrate']) {
                providers[p['provider_name']] = region['link']; // Link to TMDB watch page which redirects
             }
             return providers;
          }
        }
      }
    } catch (e) { print("Error fetching providers: $e"); }
    return {};
  }

  // 8. Adult (Compatible Mode)
  Future<List<dynamic>> getAdultMovies(String langCode) async {
    // RELAXED FILTER: "No Content" fix.
    // Instead of strict "Erotic" tags (which are missing for many regional movies),
    // we search for "Romance" genre with "Adult" flags.
    
    // 10749 = Romance
    // include_adult = true
    // sort_by = vote_average.desc (High rated) or popularity
    
    // If English, we can be stricter. If Regional, be broader.
    String query = "";
    if (langCode == 'en') {
       query = "certification_country=US&certification.gte=R&with_genres=10749";
    } else {
       query = "certification_country=IN&certification=A&with_genres=10749";
    }

    // Add region param for safety
    final url = Uri.parse('$_tmdbBaseUrl/discover/movie?api_key=$_tmdbApiKey&with_original_language=$langCode&$query&include_adult=true&sort_by=popularity.desc');
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        var results = json.decode(response.body)['results'] as List;
        
        // STRICT CLIENT-SIDE FILTER
        // Ensure we ONLY return movies that match the language exactly.
        results = results.where((m) => m['original_language'] == langCode).toList();

        // Custom Fallback: If 0 results for "Romance + Adult", try just "Adult"
        if (results.isEmpty) {
           final fallbackUrl = Uri.parse('$_tmdbBaseUrl/discover/movie?api_key=$_tmdbApiKey&with_original_language=$langCode&certification_country=IN&certification=A&include_adult=true&sort_by=popularity.desc');
           final fbResponse = await http.get(fallbackUrl);
           if (fbResponse.statusCode == 200) {
              var fbResults = json.decode(fbResponse.body)['results'] as List;
              // Strict Filter Fallback too
              return fbResults.where((m) => m['original_language'] == langCode).toList();
           }
        }
        return results;
      }
    } catch (e) { print("Error fetching adult movies: $e"); }
    return [];
  }


  // --- YOUTUBE METHODS ---

  // 1. Find Trailer (Specific)
  Future<String?> getYouTubeTrailerId(String movieTitle) async {
    return await getFirstVideoId("$movieTitle Official Trailer");
  }

  // 1. Generic Video Search (Raw Query)
  Future<String?> getFirstVideoId(String queryText) async {
    final query = Uri.encodeComponent(queryText);
    final url = Uri.parse('$_ytBaseUrl/search?part=snippet&q=$query&type=video&key=$_youtubeApiKey&maxResults=1');
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['items'] != null && data['items'].isNotEmpty) {
           return data['items'][0]['id']['videoId'];
        }
      }
    } catch (e) {
      print("YT Search Error: $e");
    }
    return null;
  }
  
  Future<String?> getYouTubeFullMovieId(String movieTitle) async {
    // 1. PRIMARY SEARCH: "Title Full Movie"
    // Duration > 45 mins to catch shorter films, but strict on keywords
    String? id = await _searchVideo(movieTitle, "full movie", minDurationMinutes: 45);
    
    // 2. DEEP SCAN: Just "Title" (if primary failed)
    // Many movies are uploaded just as "Avatar 2" without "Full Movie" text.
    // We rely on the long duration filter to pick them up.
    if (id == null) {
       id = await _searchVideo(movieTitle, "", minDurationMinutes: 45);
    }
    
    return id;
  }



  Future<String?> _searchVideo(String movieTitle, String suffix, {required int minDurationMinutes}) async {
    final query = suffix.isEmpty ? Uri.encodeComponent(movieTitle) : Uri.encodeComponent("$movieTitle $suffix");
    
    final searchUrl = Uri.parse('$_ytBaseUrl/search?part=snippet&q=$query&type=video&videoDuration=long&videoEmbeddable=true&key=$_youtubeApiKey&maxResults=20');
    
    try {
      final searchResponse = await http.get(searchUrl);
      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        if (searchData['items'] == null || searchData['items'].isEmpty) return null;

        List<String> videoIds = [];
        for (var item in searchData['items']) {
           videoIds.add(item['id']['videoId']);
        }
        
        final detailsUrl = Uri.parse('$_ytBaseUrl/videos?part=contentDetails,snippet&id=${videoIds.join(',')}&key=$_youtubeApiKey');
        final detailsResponse = await http.get(detailsUrl);
        
        if (detailsResponse.statusCode == 200) {
           final detailsData = json.decode(detailsResponse.body);
           if (detailsData['items'] != null) {
              for (var item in detailsData['items']) {
                  String title = item['snippet']['title'].toString().toLowerCase();
                  String durationIso = item['contentDetails']['duration'];
                  
                  // ENHANCED ANTI-FAKE FILTER
                  // Removed 'part 1' to allow multi-part movies
                  if (title.contains('review') || 
                      title.contains('reaction') || 
                      title.contains('explanation') ||
                      title.contains('gameplay') ||
                      title.contains('walkthrough') ||
                      title.contains('trailer') ||
                      title.contains('teaser') ||
                      title.contains('loop')) {
                     continue;
                  }
                  
                  // Duration Check
                  if (_parseDuration(durationIso) > minDurationMinutes) {
                     return item['id'];
                  }
              }
           }
        }
      }
    } catch (e) { print("YT Search Error ($minDurationMinutes min): $e"); }
    return null;
  }

  // Helper: Parse Duration "PT1H30M" -> Minutes
  int _parseDuration(String isoDuration) {
    // Simple regex parse for Hours and Minutes
    // Examples: PT1H30M20S, PT2H, PT90M
    try {
      final RegExp regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?');
      final match = regex.firstMatch(isoDuration);
      
      if (match != null) {
        int hours = int.tryParse(match.group(1) ?? '0') ?? 0;
        int minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
        return (hours * 60) + minutes;
      }
    } catch (e) { print("Date Parse Error: $e"); }
    return 0;
  }

  // 2. Fetch Comments for Sentiment
  Future<List<String>> getComments(String videoId) async {
    final url = Uri.parse('$_ytBaseUrl/commentThreads?part=snippet&videoId=$videoId&maxResults=50&key=$_youtubeApiKey');
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<String> comments = [];
        if (data['items'] != null) {
          for (var item in data['items']) {
             String text = item['snippet']['topLevelComment']['snippet']['textDisplay'];
             comments.add(text);
          }
        }
        return comments;
      }
    } catch (e) {
      print("YT Comments Error: $e");
    }
    return [];
  }
}

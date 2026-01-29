import 'dart:convert';
import 'package:http/http.dart' as http;

class TmdbService {
  final String _apiKey = "c58cfa7df3f56c79136d86a8f505f7b6";
  final String _baseUrl = "https://api.themoviedb.org/3";

  // Search TMDB to get metadata for a YouTube Title
  Future<Map<String, dynamic>> findMovieMetadata(String query, String lang) async {
    try {
      // 1. Clean the query (Remove "Full Movie", "4K", etc.)
      String cleanQuery = _cleanTitle(query);
      if (cleanQuery.isEmpty) return {};

      final url = Uri.parse("$_baseUrl/search/movie?api_key=$_apiKey&query=$cleanQuery&language=en-US");
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          return data['results'][0]; // Return best match
        }
      }
    } catch (e) {
      print("TMDB Error: $e");
    }
    return {};
  }
  
  // Get official trailer (Rank 1 for direct play if needed)
  Future<String?> getOfficialTrailer(int movieId) async {
    try {
      final url = Uri.parse("$_baseUrl/movie/$movieId/videos?api_key=$_apiKey");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List;
        // Find 'Trailer' from 'YouTube'
        final trailer = results.firstWhere(
          (v) => v['site'] == 'YouTube' && v['type'] == 'Trailer',
          orElse: () => null
        );
        return trailer?['key'];
      }
    } catch (_) {}
    return null;
  }

  String _cleanTitle(String title) {
    // Aggressive cleaning to find the *actual* movie name
    // Remove "Full Movie", "HD", "4K", emojis, parentheses, brackets
    String clean = title.replaceAll(RegExp(r'\[.*?\]|\(.*?\)|\|'), '') // Brackets/Parens
                        .replaceAll(RegExp(r'Full Movie|Movie|HD|4K|1080p|BluRay|Malayalam|Tamil|Hindi|English|Telugu', caseSensitive: false), '')
                        .replaceAll(RegExp(r'[^\w\s]'), '') // Remove special chars/emojis
                        .trim();
    return clean;
  }
}

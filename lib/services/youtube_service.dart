import 'dart:convert';
import 'package:http/http.dart' as http;

class YouTubeService {
  final String _apiKey = "AIzaSyCX6iHLdn_wC8t_dzYmrtt9U34KGIi3tC0";
  final String _baseUrl = "https://www.googleapis.com/youtube/v3";

  // Rank Top 10 Full Movies by View Count
  Future<List<dynamic>> searchTopMovies(String language, {bool isAdult = false, String genre = ''}) async {
    // Construct Query
    // Normal: "Malayalam full movie", "Action full movie malayalam"
    // Adult: "Romantic scenes malayalam", "18+ web series malayalam" (SafeSearch compatible)
    
    String query = "";
    if (isAdult) {
      // YouTube restricts strict "porn", but "Romantic Scene" or "Web Series" finds "spicy" content allowed on YT.
      query = "$language romantic scenes web series 18+";
    } else {
      query = "$language full movie $genre";
    }

    try {
      final url = Uri.parse(
        "$_baseUrl/search?part=snippet&q=$query&type=video&videoDuration=long&order=viewCount&maxResults=10&key=$_apiKey"
      );
      
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['items'];
      } else {
        print("YT Search Error: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("YT Service Error: $e");
    }
    return [];
  }

  Future<String> getVideoStats(String videoId) async {
    try {
      final url = Uri.parse("$_baseUrl/videos?part=statistics&id=$videoId&key=$_apiKey");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['items'].isNotEmpty) {
           final views = data['items'][0]['statistics']['viewCount'];
           return _formatViews(views); 
        }
      }
    } catch (_) {}
    return "N/A";
  }
  
  Future<List<String>> getTopComments(String videoId) async {
    try {
      final url = Uri.parse("$_baseUrl/commentThreads?part=snippet&videoId=$videoId&maxResults=10&order=relevance&key=$_apiKey");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<String> comments = [];
        for (var item in data['items']) {
          final text = item['snippet']['topLevelComment']['snippet']['textDisplay'];
          // Remove HTML tags
          comments.add(text.replaceAll(RegExp(r'<[^>]*>'), ''));
        }
        return comments;
      }
    } catch (_) {}
    return [];
  }

  String _formatViews(String? viewCount) {
    if (viewCount == null) return "0";
    int views = int.tryParse(viewCount) ?? 0;
    if (views >= 1000000) return "${(views / 1000000).toStringAsFixed(1)}M";
    if (views >= 1000) return "${(views / 1000).toStringAsFixed(1)}K";
    return viewCount;
  }
}

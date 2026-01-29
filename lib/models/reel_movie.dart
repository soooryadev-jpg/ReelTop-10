class ReelMovie {
  // YouTube Data (Ranking Source)
  final String videoId;
  final String ytTitle;
  final String viewCount;
  final String channelTitle;
  
  // TMDB Data (Metadata Source)
  final String tmdbTitle; // Clean title
  final String posterPath;
  final String backdropPath;
  final String overview;
  final double rating;
  final String releaseDate;
  
  // Flags
  final bool isAdult;

  ReelMovie({
    required this.videoId,
    required this.ytTitle,
    required this.viewCount,
    required this.channelTitle,
    required this.tmdbTitle,
    required this.posterPath,
    required this.backdropPath,
    required this.overview,
    required this.rating,
    required this.releaseDate,
    required this.isAdult,
  });
  
  String get fullPosterUrl => posterPath.isNotEmpty 
      ? "https://image.tmdb.org/t/p/w500$posterPath" 
      : "https://i.ytimg.com/vi/$videoId/hqdefault.jpg"; // Fallback to YT thumbnail
      
  String get fullBackdropUrl => backdropPath.isNotEmpty
      ? "https://image.tmdb.org/t/p/original$backdropPath"
      : "https://i.ytimg.com/vi/$videoId/maxresdefault.jpg";
}

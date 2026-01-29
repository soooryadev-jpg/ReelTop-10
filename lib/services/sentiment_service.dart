class SentimentService {
  
  // A mini AFINN-like dictionary
  static final Map<String, int> _lexicon = {
    'masterpiece': 5, 'amazing': 5, 'breathtaking': 5, 'perfect': 5, 'incredible': 5,
    'excellent': 4, 'outstanding': 4, 'superb': 4, 'awesome': 4, 'loved': 4,
    'good': 3, 'great': 3, 'exciting': 3, 'beautiful': 3, 'liked': 3, 'nice': 3,
    'cool': 2, 'fun': 2, 'okay': 1, 'fine': 1, 'engaging': 3, 'solid': 3,
    'boring': -2, 'slow': -2, 'bad': -3, 'disappointing': -3, 'awful': -4,
    'terrible': -5, 'trash': -5, 'worst': -5, 'hate': -4, 'waste': -4,
    'predictable': -2, 'flaw': -2, 'mediocre': -3, 'overrated': -3, 'average': -1,
    'goosebumps': 4, 'chills': 4, 'oscar': 4, 'epic': 4, 'legend': 4, 'gem': 4,
    'cringe': -4, 'woke': -1, 'classic': 4, 'hype': 1, 'flop': -5, 'mid': -2
  };

  // Analyze a single sentence
  int _getScore(String text) {
    int score = 0;
    List<String> words = text.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    
    for (String word in words) {
      if (_lexicon.containsKey(word)) {
        score += _lexicon[word]!;
      }
    }
    return score;
  }

  // Main Analysis function (Multi-Source)
  Map<String, dynamic> analyzeComments(Map<String, List<String>> sourceComments) {
    int totalPositive = 0;
    int totalNegative = 0;
    int totalCount = 0;
    
    // Weights: YT=0.4, Tele=0.2, Insta=0.2, FB=0.2
    double weightedScoreSum = 0.0;
    double totalWeight = 0.0;
    
    Map<String, double> sourceWeights = {
      'YouTube': 0.4,
      'Telegram': 0.2,
      'Instagram': 0.2,
      'Facebook': 0.2
    };

    List<Map<String, dynamic>> allScoredComments = [];

    sourceComments.forEach((source, comments) {
        int pos = 0;
        int neg = 0;
        int neu = 0;
        
        for (String comment in comments) {
           int score = _getScore(comment);
           allScoredComments.add({'text': comment, 'score': score, 'source': source});
           
           if (score > 0) pos++;
           else if (score < 0) neg++;
           else neu++;
        }
        
        // Fix: Ignore neutrals in score calculation
        int opinionated = pos + neg;
        
        if (comments.isNotEmpty) {
           double sourceScore = 50.0; // Default if only neutrals
           if (opinionated > 0) {
              sourceScore = (pos / opinionated) * 100;
           } else if (neu > 0) {
              // If only neutrals found, check if they are biased
              sourceScore = 60.0; // Mildly positive default for harmless comments
           }

           weightedScoreSum += sourceScore * (sourceWeights[source] ?? 0.2);
           totalWeight += (sourceWeights[source] ?? 0.2);
           
           totalPositive += pos;
           totalNegative += neg;
           totalCount += (pos + neg + neu);
        }
    });
    
    // Calculate Final Weighted Score
    double finalScore = totalWeight > 0 ? (weightedScoreSum / totalWeight) : 0.0;

    // Filter out very short spam, but keep short genuine reviews like "Great movie!"
    allScoredComments.removeWhere((e) => (e['text'] as String).length < 5);
    
    // Sort by Score descending
    allScoredComments.sort((a, b) => b['score'].compareTo(a['score']));
    
    // Get Top 5 Positive
    List<Map<String, dynamic>> bestComments = allScoredComments.take(5).toList();
    
    // Get Top 5 Critical
    List<Map<String, dynamic>> worstComments = allScoredComments.reversed
        .where((e) => (e['score'] as int) < 0)
        .take(5)
        .toList();

    // Create Summary
    String summary = "";
    if (bestComments.isNotEmpty) {
      summary += "👍 \"${_truncate(_cleanHtml(bestComments.first['text']), 80)}\"";
    }
    if (worstComments.isNotEmpty) {
      summary += "\n👎 \"${_truncate(_cleanHtml(worstComments.first['text']), 80)}\"";
    }
    if (summary.isEmpty) summary = "Not enough detailed data from sources.";

    return {
      'score': finalScore,
      'positive': totalPositive,
      'negative': totalNegative,
      'total': totalCount,
      'summary': summary,
      'best_comments': bestComments,
      'worst_comments': worstComments
    };
  }
  
  String _cleanHtml(String html) {
     return html.replaceAll(RegExp(r'<[^>]*>'), '');
  }
  
  String _truncate(String text, int length) {
    if (text.length <= length) return text;
    return "${text.substring(0, length)}...";
  }
}

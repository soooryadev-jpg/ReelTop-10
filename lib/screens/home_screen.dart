import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/movie_provider.dart';
import 'movie_detail_screen.dart';
import 'person_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => Provider.of<MovieProvider>(context, listen: false).loadMovies());
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MovieProvider>(context);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset('assets/images/logo.png', height: 40)
        ),
        centerTitle: true,
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.search, color: Colors.white))],
      ),
      body: provider.isLoading 
          ? const Center(child: CircularProgressIndicator(color: Colors.red)) 
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Hero Section (Use Top Pick #1)
                   if (provider.topPicks.isNotEmpty) _buildHero(context, provider.topPicks[0]),
                   
                   const SizedBox(height: 20),
                   
                   // Language Selector
                   _buildLanguageSelector(provider),
                   
                   const SizedBox(height: 15),

                   // Genre Selector
                   _buildGenreSelector(provider),
                   
                   const SizedBox(height: 10),

                   // If Genre Selected, Show Grid
                   if (provider.selectedGenreId != 0)
                      _buildGenreGrid(context, provider)
                   else
                       Column(
                        children: [
                             // SECTION 1: Our Top 10 Picks
                             _buildSectionTitle("Our Top 10 Picks 🏆"),
                             _buildMovieRow(context, provider.topPicks),
                             
                             const SizedBox(height: 20),
                            
                             // SECTION 2: Top 10 Series (Dynamic Title)
                             _buildSectionTitle("Top 10 ${provider.selectedLanguage == 'en' ? '' : _getLangName(provider.selectedLanguage)} Series 📺"),
                             _buildMovieRow(context, provider.topSeries),

                             const SizedBox(height: 20),

                             // SECTION 3: Just Released Reviews
                             _buildSectionTitle("Just Released Reviews 🎬"),
                             _buildMovieRow(context, provider.recentReviews),

                             const SizedBox(height: 20),

                             // SECTION 4: Documentaries (Dynamic Title)
                             _buildSectionTitle("Top ${provider.selectedLanguage == 'en' ? '' : _getLangName(provider.selectedLanguage)} Documentaries 🌍"),
                             _buildMovieRow(context, provider.documentaries),
                             
                             const SizedBox(height: 20),
                             
                             // SECTION 5: Trending Stars
                             _buildSectionTitle("Trending Stars ⭐"),
                             _buildPeopleRow(context, provider.topPeople),

                             const SizedBox(height: 20),

                             // SECTION 6: Global Top 10
                             _buildSectionTitle("Global Top 10 🔥"),
                             _buildMovieRow(context, provider.trendingMovies),

                             const SizedBox(height: 20),

                             // SECTION 7: Strictly 18+ (Adult)
                             // Only show if content exists (and language allows)
                             if (provider.adultMovies.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Row(
                                    children: [
                                      const Text("Strictly 18+", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                                        child: const Text("A-RATED", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                      )
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _buildMovieRow(context, provider.adultMovies),
                             ]
                        ],
                      ),
                   
                   const SizedBox(height: 50),
                ],
              ),
            ),
    );
  }

  Widget _buildLanguageSelector(MovieProvider provider) {
    final languages = {'en': 'English', 'ml': 'Malayalam', 'ta': 'Tamil', 'hi': 'Hindi', 'te': 'Telugu', 'kn': 'Kannada', 'ko': 'Korean'};
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: languages.entries.map((entry) {
           final isSelected = provider.selectedLanguage == entry.key;
           return Padding(
             padding: const EdgeInsets.only(right: 10),
             child: ChoiceChip(
               label: Text(entry.value, style: TextStyle(color: isSelected ? Colors.black : Colors.white, fontSize: 12)),
               selected: isSelected,
               selectedColor: const Color(0xFFD4AF37), // Gold
               backgroundColor: const Color(0xFF202020),
               onSelected: (bool selected) {
                 if (selected) provider.setLanguage(entry.key);
               },
             ),
           );
        }).toList(),
      ),
    );
  }

  Widget _buildGenreSelector(MovieProvider provider) {
    // Genres List including Custom 18+
    final genres = [
      {'id': 0, 'name': 'All'},
      {'id': 28, 'name': 'Action'},
      {'id': 35, 'name': 'Comedy'},
      {'id': 53, 'name': 'Thriller'},
      {'id': 27, 'name': 'Horror'},
      {'id': 10749, 'name': 'Romance'},
      {'id': 18, 'name': 'Drama'},
      {'id': 878, 'name': 'Sci-Fi'},
      {'id': 999, 'name': '18+ Adult'}, // Custom New Genre
    ];
    
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: genres.length,
        itemBuilder: (ctx, i) {
           final g = genres[i];
           final id = g['id'] as int;
           final name = g['name'] as String;
           final isSelected = provider.selectedGenreId == id;
           final isAdult = id == 999;

           return Padding(
             padding: const EdgeInsets.only(right: 8),
             child: ChoiceChip(
               label: Text(name, style: TextStyle(
                 color: isSelected ? Colors.white : (isAdult ? Colors.red : Colors.white70), 
                 fontSize: 12,
                 fontWeight: isAdult ? FontWeight.bold : FontWeight.normal
               )),
               selected: isSelected,
               selectedColor: isAdult ? Colors.red : Colors.redAccent,
               backgroundColor: const Color(0xFF1F1F1F),
               side: BorderSide(
                 color: isSelected 
                   ? (isAdult ? Colors.red : Colors.redAccent) 
                   : (isAdult ? Colors.red.withOpacity(0.5) : Colors.grey.shade800)
               ),
               onSelected: (bool selected) {
                 if (selected) provider.filterByGenre(id);
               },
             ),
           );
        },
      ),
    );
  }

  Widget _buildHero(BuildContext context, Movie movie) {
     return Stack(
       children: [
         Container(
           height: 500,
           width: double.infinity,
           decoration: BoxDecoration(
             image: DecorationImage(
               image: CachedNetworkImageProvider("https://image.tmdb.org/t/p/original${movie.posterPath}"),
               fit: BoxFit.cover,
               colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.3), BlendMode.darken)
             )
           ),
         ),
         Container(
           height: 500,
           decoration: const BoxDecoration(
             gradient: LinearGradient(
               colors: [Colors.black, Colors.transparent],
               begin: Alignment.bottomCenter,
               end: Alignment.center,
             )
           ),
         ),
         Positioned(
           bottom: 20,
           left: 20,
           right: 20,
           child: Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
                Text(movie.title, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(movie.overview, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                  onPressed: () => _openDetail(context, movie),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text("Analyze Vibe", style: TextStyle(fontWeight: FontWeight.bold))
                )
             ],
           ),
         )
       ],
     );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildMovieRow(BuildContext context, List<Movie> movies) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: movies.length,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
           final movie = movies[index];
           return GestureDetector(
             onTap: () => _openDetail(context, movie),
             child: Container(
               width: 130,
               margin: const EdgeInsets.only(right: 12),
               child: Stack(
                 children: [
                   Container(
                     decoration: BoxDecoration(
                       borderRadius: BorderRadius.circular(8),
                       image: DecorationImage(
                        image: CachedNetworkImageProvider(
                          "https://image.tmdb.org/t/p/w500${movie.posterPath}",
                        ),
                        fit: BoxFit.cover
                       )
                     ),
                   ),
                   // NEW: Vibe Score Badge
                   if (movie.vibeScore > 0)
                     Positioned(
                       top: 5,
                       right: 5,
                       child: Container(
                         padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                         decoration: BoxDecoration(
                           color: Colors.black.withOpacity(0.7),
                           borderRadius: BorderRadius.circular(4),
                           border: Border.all(color: Colors.amber.withOpacity(0.5))
                         ),
                         child: Row(
                           children: [
                             const Icon(Icons.local_fire_department, color: Colors.amber, size: 12),
                             const SizedBox(width: 2),
                             Text((movie.vibeScore/10).toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                           ],
                         ),
                       ),
                     )
                 ],
               ),
             ),
           );
        },
      ),
    );
  }
  
  Widget _buildGenreGrid(BuildContext context, MovieProvider provider) {
     final movies = provider.genreMovies;
     if (movies.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No content found.", style: TextStyle(color: Colors.grey))));
     
     return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
           crossAxisCount: 3, 
           childAspectRatio: 0.6,
           crossAxisSpacing: 10, 
           mainAxisSpacing: 10
        ),
        itemCount: movies.length,
        itemBuilder: (context, index) {
           final movie = movies[index];
           return GestureDetector(
             onTap: () => _openDetail(context, movie),
             child: Container(
               decoration: BoxDecoration(
                 borderRadius: BorderRadius.circular(8),
                 image: DecorationImage(
                   image: CachedNetworkImageProvider("https://image.tmdb.org/t/p/w500${movie.posterPath}"),
                   fit: BoxFit.cover
                 )
               ),
             ),
           );
        },
     );
  }

  Widget _buildPeopleRow(BuildContext context, List<Person> people) {
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: people.length,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
           final person = people[index];
           return GestureDetector(
             onTap: () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => PersonDetailScreen(person: person)));
             },
             child: Container(
               width: 110,
               margin: const EdgeInsets.only(right: 12),
               child: Column(
                 children: [
                   ClipOval(
                     child: CachedNetworkImage(
                       imageUrl: "https://image.tmdb.org/t/p/w200${person.profilePath}",
                       height: 100, width: 100, fit: BoxFit.cover,
                       errorWidget: (context, url, error) => const Icon(Icons.person, size: 50, color: Colors.grey),
                     ),
                   ),
                   const SizedBox(height: 8),
                   Text(person.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                   Text("Rating: ${person.popularity.toInt()}", style: const TextStyle(color: Colors.amber, fontSize: 10))
                 ],
               ),
             ),
           );
        },
      ),
    );
  }

  String _getLangName(String code) {
    final map = {'en': 'English', 'ml': 'Malayalam', 'ta': 'Tamil', 'hi': 'Hindi', 'te': 'Telugu', 'kn': 'Kannada', 'ko': 'Korean'};
    return map[code] ?? '';
  }

  void _openDetail(BuildContext context, Movie movie) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => MovieDetailScreen(movie: movie)));
  }
}

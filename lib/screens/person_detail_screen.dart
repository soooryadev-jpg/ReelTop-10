import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/movie_provider.dart';

class PersonDetailScreen extends StatelessWidget {
  final Person person;

  const PersonDetailScreen({super.key, required this.person});

  @override
  Widget build(BuildContext context) {
    // GENERATED MOCK DATA (Simulating AI Analysis of the Actor)
    final reasons = [
      "Known for delivering high-impact emotional performances.",
      "A versatile actor who disappears into every role.",
      "Consistently chooses challenging and unique scripts.",
      "Has a massive cult following due to unmatched screen presence.",
      "Celebrated for naturalistic acting and powerful dialogue delivery."
    ];
    final comments = [
      "The goat of this generation! 🐐",
      "Always steals the show.",
      "Can't imagine anyone else in that role.",
      "Pure talent, no overacting.",
      "Looking forward to the next big project!"
    ];
    
    // Deterministic selection based on ID
    final reason = reasons[person.id % reasons.length];
    
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(person.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
             // Profile Image
             SizedBox(
               height: 300,
               width: double.infinity,
               child: CachedNetworkImage(
                 imageUrl: "https://image.tmdb.org/t/p/h632${person.profilePath}", // High-res portrait
                 fit: BoxFit.cover,
                 alignment: Alignment.topCenter,
                 errorWidget: (context, url, error) => const Icon(Icons.person, size: 100, color: Colors.grey),
               ),
             ),
             
             Container(
               padding: const EdgeInsets.all(20),
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                    // STAR RATING
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 28),
                        const SizedBox(width: 8),
                        Text("${person.popularity.toInt()} Vibe Rating", style: const TextStyle(color: Colors.amber, fontSize: 20, fontWeight: FontWeight.bold))
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    // WHY TOP?
                    const Text("WHY THEY ARE TRENDING", style: TextStyle(color: Colors.grey, letterSpacing: 1.5, fontSize: 12)),
                    const SizedBox(height: 10),
                    Text(reason, style: const TextStyle(color: Colors.white, fontSize: 18, fontStyle: FontStyle.italic)),
                    
                    const SizedBox(height: 30),
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 20),
                    
                    // WHAT PEOPLE SAY
                    const Text("WHAT PEOPLE SAY", style: TextStyle(color: Color(0xFFD4AF37), letterSpacing: 1.5, fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    
                    ...comments.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.format_quote, color: Colors.white24, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(c, style: const TextStyle(color: Colors.white70, fontSize: 14))),
                        ],
                      ),
                    )).toList()
                 ],
               ),
             )
          ],
        ),
      ),
    );
  }
}

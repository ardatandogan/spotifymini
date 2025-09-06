import 'package:flutter/material.dart'; 
import 'package:cached_network_image/cached_network_image.dart';  
import 'player_page.dart'; 
import 'favorites_manager.dart';  

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  _FavoritesPageState createState() => _FavoritesPageState();  
}

class _FavoritesPageState extends State<FavoritesPage> {
  late FavoritesManager _favoritesManager;  //favori yönetme objesi
  List<Map<String, dynamic>> _favorites = [];  //favori listesi

  @override
  void initState() {
    super.initState();  
    _favoritesManager = FavoritesManager();  
    _loadFavorites();  
  }

//favorileri al
  Future<void> _loadFavorites() async {
    final favorites = await _favoritesManager.getFavorites();  
    setState(() {
      _favorites = favorites;  
    });
  }

  // Favorilerden şarkı sil
  Future<void> _removeFavorite(Map<String, dynamic> track) async {
    await _favoritesManager.removeFromFavorites(track);
    await _loadFavorites();
    
    // Kullanıcıya bildirim göster
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${track['title']} removed from favorites'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Undo',
          textColor: Colors.white,
          onPressed: () async {
            await _favoritesManager.addToFavorites(track);
            await _loadFavorites();
          },
        ),
      ),
    );
  }

  @override
  //sayfa tasarımı
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Favorites'),  
        backgroundColor: Colors.black,  
        elevation: 0,  
      ),
      body: _favorites.isEmpty
          ? Center( 
             // favori yokkenki boş durum ekranı
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,  
                children: [
                  Icon(Icons.favorite_border, size: 80, color: Colors.grey),  
                  SizedBox(height: 20),  
                  Text(
                    'No favorite tracks yet', 
                    style: TextStyle(fontSize: 18, color: Colors.grey),  
                  ),
                  SizedBox(height: 10),  
                  Text(
                    'Add songs you like to your favorites', 
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]), 
                  ),
                ],
              ),
            )

            // favoriler listesi buildi
          : ListView.builder(  
              itemCount: _favorites.length,  
              itemBuilder: (context, index) {  
                final track = _favorites[index];  
                final imageUrl = track['artwork']['1000x1000'] ??
                    track['artwork']['480x480'] ??
                    '';  
                  // Liste öğeleri - Kaydırarak silme özelliği ile
                return Dismissible(
                  key: Key(track['id'].toString()),
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.only(left: 20),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.white, size: 30),
                        SizedBox(width: 10),
                        Text(
                          'Remove from Favorites',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  secondaryBackground: Container(
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Remove from Favorites',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(Icons.delete, color: Colors.white, size: 30),
                      ],
                    ),
                  ),
                  onDismissed: (direction) {
                    _removeFavorite(track);
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[850],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(  
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: CachedNetworkImage(  
                          imageUrl: imageUrl,  
                          width: 50,  
                          height: 50,  
                          fit: BoxFit.cover,  
                          errorWidget: (_, __, ___) => Container(  
                            color: Colors.grey[900],  
                            child: Icon(Icons.music_note, size: 30, color: Colors.white70),  
                          ),
                        ),
                      ),
                      title: Text(
                        track['title'],
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),  
                      subtitle: Text(
                        track['user']['name'],
                        style: TextStyle(color: Colors.grey[400]),
                      ), 
                      trailing: Icon(Icons.favorite, color: Colors.green),  
                      onTap: () {  
                        Navigator.push(  //çalma sayfasına yönlendir
                          context,
                          MaterialPageRoute(
                            builder: (context) => PlayerPage(track: Map<dynamic, dynamic>.from(track)),  // şarkıyı çalma sayfasına yolla
                          ),
                        ).then((_) => _loadFavorites());  //geri dönüldüğünde favorileri yeniden yükle
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
} 
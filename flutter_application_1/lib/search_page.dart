import 'dart:convert';  
import 'dart:math';  
import 'package:flutter/material.dart';  
import 'package:http/http.dart' as http;  
import 'player_page.dart';  
import 'package:cached_network_image/cached_network_image.dart';  
import 'audio_service.dart';  


class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  _SearchPageState createState() => _SearchPageState();
}


class _SearchPageState extends State<SearchPage> {

  List<dynamic> tracks = [];  // search result listesi
  List<dynamic> recommendedTracks = [];  // trending listesi
  List<dynamic> randomTracks = [];  // just for you listesi
  
  
  bool _isLoading = false;  
  bool _hasSearched = false;  
  
  // controllerlar
  final TextEditingController _controller = TextEditingController();  //search box controller
  final Random _random = Random();  // random sayı
  late AudioService _audioService;  // ses servisi
  

  final List<String> _randomSearches = [
    "pop", "rock", "jazz", "electronic", "hip hop", 
    "dance", "chill", "party", "workout",
    "summer",
    "vocal", "house", "lofi"
  ];

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();  
    _loadInitialData();  
  }


  // başlangıç verilerini yükle
  Future<void> _loadInitialData() async {
    await Future.wait([
      _fetchRecommendedSongs(),  
      _fetchRandomSongs()  
    ]);
  }

  // API den veri çekme
  Future<List<dynamic>> _fetchFromApi(String endpoint, {String? query}) async {
    try {
      final url = Uri.parse('https://discoveryprovider.audius.co/v1/tracks/$endpoint' //request
          '${query != null ? '?query=$query&' : '?'}'
          'app_name=myApp&limit=20');
      final res = await http.get(url); //bekleme
      if (res.statusCode == 200) { //şarkıyı çekebildik mi
        final data = json.decode(res.body);
        return data['data'];
      }
      print("API error: ${res.statusCode}");
      return [];
    } catch (e) {
      print("Error fetching from API: $e");
      return [];
    }
  }

  // Trending şarkıları getir
  Future<void> _fetchRecommendedSongs() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    final tracks = await _fetchFromApi('trending');
    //çalışırsa
    if (mounted) {
      setState(() {
        recommendedTracks = tracks;
        _isLoading = false;
      });
    }
  }

  
  // Just For you için Şarkıları getir
  String _getRandomCategory() => _randomSearches[_random.nextInt(_randomSearches.length)];
  Future<void> _fetchRandomSongs() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    final tracks = await _fetchFromApi('search', query: _getRandomCategory());
    if (tracks.isNotEmpty) {
      tracks.shuffle(_random);
    }
    if (mounted) {
      setState(() {
        randomTracks = tracks;
        _isLoading = false;
      });
    }
  }


  // Şarkı arama fonksiyonu
  Future<void> searchSongs(String query) async {
    if (query.trim().isEmpty) {
      if (mounted) {
        setState(() {
          tracks = [];
          _hasSearched = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasSearched = true;
      });
    }
    final results = await _fetchFromApi('search', query: query);
    if (mounted) {
      setState(() {
        tracks = results;
        _isLoading = false;
      });
    }
  }


  // Şarkı kartını buildle
  Widget _buildTrackItem(dynamic track) {
    final imageUrl = track['artwork']['1000x1000'] ??
        track['artwork']['480x480'] ??
        '';
    
    return InkWell(
      //tıklandığında player page'e yönlendirme yapısı
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PlayerPage(track: Map<dynamic, dynamic>.from(track)),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Şarkı kapak resmi
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              width: 150,
              height: 150,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                width: 150,
                height: 150,
                child: Icon(Icons.music_note, size: 50, color: Colors.white70),
              ),
            ),
          ),
          SizedBox(height: 8),
          // Şarkı adı
          SizedBox(
            width: 150,
            child: Text(
              track['title'],
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(height: 4),
          // Sanatçı adı
          SizedBox(
            width: 150,
            child: Text(
              track['user']['name'],
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }


  // Arama sonuçları widget'ı


  Widget _buildSearchResults() {
    // arama sonrası dönen yükleme animasyonu
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(const Color.fromARGB(255, 24, 230, 51)),
        ),
      );
    }
  
    // Arama sonuçları listesi
    return ListView.builder(
      itemCount: tracks.length,
      itemBuilder: (context, index) {
        final track = tracks[index];
        final imageUrl = track['artwork']['1000x1000'] ??
            track['artwork']['480x480'] ??
            '';
        return ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                width: 50,
                height: 50,
                child: Icon(Icons.music_note, size: 25, color: Colors.white70),
              ),
            ),
          ),
          title: Text(track['title']),
          subtitle: Text(track['user']['name']),
          onTap: () {
            //player page'i aç
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlayerPage(track: Map<dynamic, dynamic>.from(track)),
              ),
            );
          },
        );
      },
    );
  }


  // Ana sayfa widget'ı (Trending ve Just For You)


  Widget _buildRecommendations() {
    // anasayfa yenilendiginde gelen animasyon
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(const Color.fromARGB(255, 40, 180, 71)),
        ),
      );
    }

    //Aşağı çekince inen yenileme animayonu
    return RefreshIndicator(
      onRefresh: () async {
        await _fetchRandomSongs();
      },
      color: const Color.fromARGB(255, 3, 209, 54),
      child: SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [


            // Trending This Week bölümü
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                'Trending This Week',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(
              height: 200,
              child: recommendedTracks.isEmpty
                ? Center(child: Text('Loading...', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: min(recommendedTracks.length, 10),
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: _buildTrackItem(recommendedTracks[index]),
                      );
                    },
                  ),
            ),
            SizedBox(height: 24),
            


            // Just For You bölümü
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Just For You',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(
              height: 200,
              child: randomTracks.isEmpty
                ? Center(child: Text('Loading...', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: min(randomTracks.length, 10),
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: _buildTrackItem(randomTracks[index]),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }



  //arama kutusu buildi
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Arama Kutusu
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(15),
                ),
                child: TextField(
                  controller: _controller,
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search for songs or artists',
                    hintStyle: TextStyle(color: Colors.grey),
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                    suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            _controller.clear();
                            searchSongs('');
                          },
                        )
                      : null,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 18),
                  ),
                  onChanged: (value) {
                    if (value.isEmpty) {
                      searchSongs('');
                    }
                  },
                  onSubmitted: searchSongs,
                ),
              ),
            ),
            Expanded(
              child: _hasSearched ? _buildSearchResults() : _buildRecommendations(),
            ),
          ],
        ),
      ),
    );
  }
}

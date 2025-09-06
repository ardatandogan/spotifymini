import 'package:flutter/material.dart';  
import 'search_page.dart';  
import 'favorites_page.dart';  
import 'audio_service.dart';  
import 'player_page.dart';  

void main() {
  runApp(MyApp());  
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  _MyAppState createState() => _MyAppState();  //state oluşturmak
}

class _MyAppState extends State<MyApp> {
  late AudioService _audioService;  //audio servis objesi
  
  @override
  //audio servisi başlat
  void initState() {
    super.initState();  
    _audioService = AudioService();  
  }
  
  @override
   // uygulama kapanırken audio servisi temizle
  void dispose() {
    _audioService.dispose();  
    super.dispose();  
  }
  
  @override
  //uygulama teması ayarları
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spotify Mini',  
      theme: ThemeData.dark().copyWith(  
        primaryColor: Colors.greenAccent,  
        scaffoldBackgroundColor: Colors.black,  
        appBarTheme: AppBarTheme(backgroundColor: Colors.black),  
        bottomNavigationBarTheme: BottomNavigationBarThemeData(  
          backgroundColor: Colors.black,  
          selectedItemColor: Colors.green,  
          unselectedItemColor: Colors.grey,  
        ),
      ),
      home: HomePage(),  // Ana sayfa
    );
  }
}





class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();  
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;  
   //sayfa listesi
  final List<Widget> _pages = [ 
    SearchPage(),  
    FavoritesPage(),  
  ];
  
  late AudioService _audioService;  //ses servisi nesnesi 
  bool _isPlaying = false;  
  Map<dynamic, dynamic>? _currentTrack;  
  
  @override

  void initState() {
    super.initState();  
    _audioService = AudioService();  
    
    // oynatılan şarkıyı dinle
    _audioService.currentTrackStream.listen((track) {
      if (mounted) {  //dispose edilmediyse
        setState(() {
          _currentTrack = track;  //güncelle
        });
      }
    });
    
    // oynatma durumunu güncelle
    _audioService.isPlayingStream.listen((isPlaying) {
      if (mounted) {  
        setState(() {
          _isPlaying = isPlaying;  //çalmayı güncelle
        });
      }
    });
  }

//butonla player page e git
  void _openPlayerPage() {
    if (_currentTrack == null) return;  //current track yoksa işlemi sonlandır
    Navigator.push(  
      context,
      MaterialPageRoute(
        builder: (context) => PlayerPage(track: _currentTrack!),  //şarkıyı buildle göster
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    //ekran boyutlarını al
    final mediaQuery = MediaQuery.of(context);  
    final bottomPadding = mediaQuery.padding.bottom;  
    
    return Scaffold(
      
      body: SafeArea(
        bottom: false, 
        child: _pages[_selectedIndex],  // seçili sayfayı gösterir
      ),
      extendBody: true, 

      // bottom navigation bar tasarımı
      bottomNavigationBar: BottomAppBar(  
        color: const Color.fromARGB(255, 0, 0, 0),  
        shape: CircularNotchedRectangle(),  
        notchMargin: 8.0,  
        height: 56 + bottomPadding, 
        padding: EdgeInsets.only(bottom: bottomPadding), // ekranın alt padding'i kadar boşluk bırak
        child: SizedBox(
          height: 56, 
          child: Row(  
            mainAxisAlignment: MainAxisAlignment.spaceAround,  
            children: [
              Expanded(  
                // searchpage butonu
                child: InkWell(  
                  onTap: () {  
                    setState(() {
                      _selectedIndex = 0; 
                    });
                  },
                  child: Column(  
                    mainAxisSize: MainAxisSize.min,  
                    mainAxisAlignment: MainAxisAlignment.center, 
                    children: [
                      Icon(
                        Icons.search,  
                        color: _selectedIndex == 0 ? Colors.green : Colors.grey,  
                        size: 22, 
                      ),
                      const SizedBox(height: 2),  
                      Text(
                        'Search',  
                        style: TextStyle(
                          color: _selectedIndex == 0 ? Colors.green : Colors.grey,  
                          fontSize: 12,  
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(  
                // favoriler ikonu
                child: InkWell(  
                  onTap: () {  
                    setState(() {
                      _selectedIndex = 1;  
                    });
                  },
                  child: Column(  
                    mainAxisSize: MainAxisSize.min,  
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.favorite, 
                        color: _selectedIndex == 1 ? Colors.green : Colors.grey,  
                        size: 22, 
                      ),
                      const SizedBox(height: 2),  
                      Text(
                        'Favorites', 
                        style: TextStyle(
                          color: _selectedIndex == 1 ? Colors.green : Colors.grey,  
                          fontSize: 12,  
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      
      //ortadaki player page butonu
      floatingActionButton: _currentTrack != null
          ? SizedBox(
              height: 48,
              width: 48,
              child: FloatingActionButton(
                onPressed: _openPlayerPage,
                backgroundColor: Colors.green,
                shape: CircleBorder(),
                elevation: 2,
                child: Text(
                  'S',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}

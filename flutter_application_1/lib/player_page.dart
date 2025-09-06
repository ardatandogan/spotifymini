import 'package:flutter/material.dart';  
import 'package:just_audio/just_audio.dart';  
import 'package:cached_network_image/cached_network_image.dart';  
import 'favorites_manager.dart';  
import 'dart:async';  
import 'audio_service.dart';  

class PlayerPage extends StatefulWidget {
  // Çalınacak şarkı verisi
  final Map<dynamic, dynamic> track;  
  const PlayerPage({super.key, required this.track});  

  @override
  _PlayerPageState createState() => _PlayerPageState();  //player objesi
}

//şarkı stateleri (çalma-yükleme-süre-pozisyon-favori)
class _PlayerPageState extends State<PlayerPage> {
  late AudioService _audioService;  
  bool _isPlaying = false; 
  bool _isLoading = true;  
  String? _errorMessage;  
  Duration _duration = Duration.zero;  
  Duration _position = Duration.zero;  
  late FavoritesManager _favoritesManager;  
  bool _isFavorite = false;  
  
  List<StreamSubscription>? _subscriptions;

  @override
  void initState() {
    super.initState();  
    _audioService = AudioService(); 
    _favoritesManager = FavoritesManager();  

    // Mevcut pozisyonu al
    _position = _audioService.player.position;
    _duration = _audioService.player.duration ?? Duration.zero;

    // Stream aboneliklerini ayarla
    _setupSubscriptions();  
    _checkFavoriteStatus();  
    
    // açılan şarkı aynı şarkıysa pozisyonu koru, değilse baştan başlat
    if (_audioService.currentTrack != null && _audioService.currentTrack!['id'] == widget.track['id']) {
      setState(() {
        _isPlaying = _audioService.isPlaying;
        _isLoading = false;
      });
    } else {
      _playTrack();  
    }
  }

  //stream abonelikleri kontrolleri (state duration position)
  void _setupSubscriptions() {
    _subscriptions = [
      _audioService.isPlayingStream.listen((isPlaying) {
        if (mounted) setState(() {
          _isPlaying = isPlaying;
          if (isPlaying) _isLoading = false;
        });
      }),
      
      _audioService.playerStateStream.listen((state) {
        if (mounted) setState(() => _isPlaying = state.playing);
      }),
      
      _audioService.durationStream.listen((duration) {
        if (mounted && duration != Duration.zero) setState(() => _duration = duration);
      }),
      
      _audioService.positionStream.listen((position) {
        if (mounted && position <= _duration) setState(() => _position = position);
      })
    ];
  }

  Future<void> _checkFavoriteStatus() async {
    final isFavorite = await _favoritesManager.isFavorite(widget.track.cast<String, dynamic>());  
    if (mounted) {  //widget ekrandaysa
      setState(() {
        _isFavorite = isFavorite;  // Favori durumunu güncelle
      });
    }
  }

//şarkıyı oynatma fonksiyonu
  Future<void> _playTrack() async {
    setState(() {
      _isLoading = true;  // Yükleme durumunu başlat
      _errorMessage = null;  
    });
    
    try {
      await _audioService.playTrack(widget.track);  //şarkı çalmaya başlar
      if (mounted) {  
        setState(() {
          _isLoading = false;  //şarkı yüklendiği için yükleme işini sonlandır
        });
      }
    } catch (e) {
      print('Error playing track in PlayerPage: $e');  
      if (mounted) {  
        setState(() {
          _isLoading = false;  
          _errorMessage = 'Track could not be played: $e';  
        });
      }
    }
  }
//favori ekleme - çıkarma
  Future<void> _toggleFavorite() async {
    final isNowFavorite = await _favoritesManager.toggleFavorite(widget.track.cast<String, dynamic>());  
    setState(() {
      _isFavorite = isNowFavorite;  
    });

    //favori bildirimini göster 2 saniye boyunca
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFavorite 
            ? '${widget.track['title']} added to favorites'  
            : '${widget.track['title']} removed from favorites'  
        ),
        duration: Duration(seconds: 2),  
        backgroundColor: _isFavorite ? Colors.green : const Color.fromARGB(255, 158, 158, 158),  
      ),
    );
  }

//duration'ı dakika:saniye formatına dönüştür
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');  
    final minutes = twoDigits(duration.inMinutes.remainder(60));  
    final seconds = twoDigits(duration.inSeconds.remainder(60));  
    return "$minutes:$seconds";  
  }

//şarkıda başka bir pozisyona atlama
  void _seekTo(Duration position) {
    _audioService.seekTo(position);  
  }

  void _skipForward() {
    _audioService.seekForward();  
  }

  void _skipBackward() {
    _audioService.seekBackward();  
  }

  @override
  void dispose() {
    _subscriptions?.forEach((sub) => sub.cancel());
    super.dispose();
  }

  @override
  // Şarkı kapak resmini al
  Widget build(BuildContext context) {
    final artwork = widget.track['artwork']['1000x1000'] ?? 
                   widget.track['artwork']['480x480'] ??
                   '';  
    print("Player state - isLoading: $_isLoading, isPlaying: $_isPlaying, error: ${_errorMessage?.toString() ?? 'null'}");  // Debug bilgilerini konsola yazdırır
    
    //SAYFA TASARIMI
    return Scaffold(
      backgroundColor: Colors.black,  
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0,  
        title: Text('NOW PLAYING', style: TextStyle(fontSize: 16, letterSpacing: 1)),  
        centerTitle: true,  
        actions: [
          IconButton(
            //favori durumuna göre ikon rengi
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,  
              color: _isFavorite ? Colors.green : Colors.white,  
            ),
            onPressed: _toggleFavorite, 
          ),
        ],
      ),
      body: SafeArea(  
        child: Column(  
          children: [
           //widget
            Expanded(
              flex: 6,  
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),  
                child: Center(
                  child: ClipRRect(  // köşeleri yuvarlatılmış kare
                    borderRadius: BorderRadius.circular(8),  
                    child: CachedNetworkImage(  
                      imageUrl: artwork,  
                      width: double.infinity,  
                      height: double.infinity,  
                      fit: BoxFit.cover,  
                      errorWidget: (_, __, ___) => Container(  // Resim yüklenemezse gösterilecek içerik
                        color: Colors.grey[900],  
                        child: Icon(Icons.music_note, size: 120, color: Colors.white70),  
                      ),
                    ),
                  ),
                ),
              ),
            ),
            
            // Şarkı detayları
            Expanded(
              flex: 4,  
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),  
                child: Column(  
                  crossAxisAlignment: CrossAxisAlignment.start,  
                  children: [
                    Text(
                      widget.track['title'],  
                      style: TextStyle(
                        fontSize: 24, 
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),  
                      maxLines: 1,  
                      overflow: TextOverflow.ellipsis,  // taşma durumunda üç nokta gösterme
                    ),
                    SizedBox(height: 8),  
                    Text(
                      widget.track['user']['name'],  
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                    SizedBox(height: 32),  
                    
                    // şarkı yüklenirken bar animasyonu
                    if (_isLoading)  
                      LinearProgressIndicator(
                        backgroundColor: Colors.grey[800],  
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.green),  
                      )
                    else if (_errorMessage != null)  
                      Column(
                        children: [
                          Text(_errorMessage!, style: TextStyle(color: Colors.red)),  
                          SizedBox(height: 10), 
                          ElevatedButton(
                            onPressed: _playTrack,  
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green, 
                              foregroundColor: Colors.white  
                            ),
                            child: Text("Try Again"),
                          ),
                        ],
                      )
                    else  
                    // oynatılırkenki bar animasyonu
                      Column(
                        children: [
                          SliderTheme(
                            data: SliderThemeData(  
                              trackHeight: 4,  
                              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),  
                              overlayShape: RoundSliderOverlayShape(overlayRadius: 14),  
                              activeTrackColor: Colors.green,  
                              inactiveTrackColor: Colors.grey[800],  
                              thumbColor: Colors.white,  
                              overlayColor: Colors.green.withOpacity(0.3),  
                            ),
                            child: Slider(
                              min: 0,  
                              max: _duration.inSeconds.toDouble() == 0 ? 1 : _duration.inSeconds.toDouble(),  // Maksimum değer
                              value: _position.inSeconds.toDouble().clamp(0, _duration.inSeconds.toDouble() == 0 ? 1 : _duration.inSeconds.toDouble()),  // Mevcut değer
                              onChanged: (value) {
                                _seekTo(Duration(seconds: value.toInt()));  // Pozisyonu değiştirme fonksiyonu
                              },
                            ),
                          ),
                          
                          // sağ ve soldaki süreler
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),  
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,  
                              children: [
                                Text(_formatDuration(_position), style: TextStyle(color: Colors.grey)),  
                                Text(_formatDuration(_duration), style: TextStyle(color: Colors.grey)),  
                              ],
                            ),
                          ),
                        ],
                      ),
                      
                    SizedBox(height: 32),  
                    
                    // Kontrol butonları
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,  
                      children: [
                        IconButton(

                          // 10 saniye geri sar ikonu
                          icon: Icon(Icons.replay_10),  
                          iconSize: 32, 
                          onPressed: _skipBackward,  
                          color: Colors.white,  
                        ),
                        Container(
                          width: 64,  
                          height: 64,  
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,  
                            color: Colors.green,  
                          ),
                          child: IconButton(
                            icon: Icon(
                              //pause-devam iconu
                              
                              _isPlaying ? Icons.pause : Icons.play_arrow,  
                              color: Colors.white, 
                            ),
                            iconSize: 36, 
                            onPressed: () {
                              print("Play/Pause button pressed");  
                              _audioService.playPause();  
                            },
                          ),
                        ),
                        IconButton(
                          // 10 saniye ileri sar ikonu
                          icon: Icon(Icons.forward_10),  
                          iconSize: 32,  
                          onPressed: _skipForward,  
                          color: Colors.white, 
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

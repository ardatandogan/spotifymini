import 'package:just_audio/just_audio.dart';  
import 'dart:async';  
import 'dart:math';  

class AudioService {
  // tüm uygulama için tek bir ses servisi
  static final AudioService _instance = AudioService._internal();   
  factory AudioService() => _instance;  
  AudioService._internal() {
    _init();  
  }

  late AudioPlayer _player;  //ses çalma objesi
  Map<dynamic, dynamic>? _currentTrack;  //current şarkı bilgisi
  bool _isPlaying = false;  

  //broadcasters
  final StreamController<Duration> _positionController = StreamController<Duration>.broadcast();  //broadcast current şarkı position
  final StreamController<PlayerState> _playerStateController = StreamController<PlayerState>.broadcast();  //broadcast stop/playing durumu
  final StreamController<Map<dynamic, dynamic>?> _currentTrackController = StreamController<Map<dynamic, dynamic>?>.broadcast();  //broadcast şarkı info
  final StreamController<bool> _isPlayingController = StreamController<bool>.broadcast();  //broadcast isPlaying durumu
  final StreamController<Duration> _durationController = StreamController<Duration>.broadcast();  //broadcast şarkı süresi

  // Getter metodları - broadcastlenen bilgileri alıp dinlemek için stream
  AudioPlayer get player => _player;  
  Stream<Duration> get positionStream => _positionController.stream; 
  Stream<PlayerState> get playerStateStream => _playerStateController.stream;  
  Stream<Map<dynamic, dynamic>?> get currentTrackStream => _currentTrackController.stream;  
  Stream<bool> get isPlayingStream => _isPlayingController.stream;  
  Stream<Duration> get durationStream => _durationController.stream;  
  Map<dynamic, dynamic>? get currentTrack => _currentTrack;  
  bool get isPlaying => _isPlaying;  

  void _init() {
    _player = AudioPlayer();  
    
    // streami kullan
    _player.playerStateStream.listen((state) {
      _playerStateController.add(state);  
      _isPlaying = state.playing;  // çalma durumunu güncelle
      _isPlayingController.add(_isPlaying);  // çalma durumunu yayınla
    });

    _player.positionStream.listen((position) {
      final duration = _player.duration ?? Duration.zero;
      if (position <= duration) {  // pozisyonun süreyi aşmıyosa
        _positionController.add(position);  // yeni pozisyonu göster
      }
    });

    _player.durationStream.listen((duration) {
      if (duration != null && duration != Duration.zero) {  
        _durationController.add(duration);  
      }
    });
  }

  // Şarkı oynatma başlat
  Future<void> playTrack(Map<dynamic, dynamic> track) async {
    try {
      //duraklatılan şarkıyı devam ettirme
      if (_currentTrack != null && _currentTrack!['id'] == track['id']) {
        if (!_isPlaying) await _player.play();  
        return;
      }

  // yeni şarkıyı kaydet yayınla
      _currentTrack = track;  
      _currentTrackController.add(_currentTrack);  

      final streamUrl = 'https://discoveryprovider.audius.co/v1/tracks/${track['id']}/stream?app_name=myApp';  //şarkı urlsini al
      print('Playing: ${track['title']} by ${track['user']['name']}\nURL: $streamUrl');  // debug bilgisi
      
      await _player.stop();  // mevcut şarkıyı durdur
      await _player.setUrl(streamUrl);  // yeni şarkıyı yükle
      
      // pozisyon ve süreyi sıfırla
      _positionController.add(Duration.zero);
      if (_player.duration != null) {
        _durationController.add(_player.duration!);
      }
      
      await _player.play();  // şarkıyı başlat
    } catch (e) {
      print('Error playing track: $e');  
      rethrow;  
    }
  }

  // Oynatma kontrolleri durdur-duraklat-başlat
  Future<void> playPause() async => 
    _player.playing ? await _player.pause() : await _player.play();  
  Future<void> stop() async => await _player.stop();  

// dispose komutları
  Future<void> dispose() async {
    await _player.dispose();  
    await _positionController.close(); 
    await _playerStateController.close();
    await _currentTrackController.close();
    await _isPlayingController.close();
    await _durationController.close();
  }



//şarkıda belirli bir konuma atla
  Future<void> seekTo(Duration position) async => await _player.seek(position);  

// 10 saniye ileri
  Future<void> seekForward() async {
    final newPosition = _player.position + Duration(seconds: 10);  
    await _player.seek(newPosition.compareTo(_player.duration ?? Duration.zero) < 0 
      ? newPosition 
      : _player.duration ?? Duration.zero);  
  }
// 10 saniye geri
  Future<void> seekBackward() async {
    final newPosition = _player.position - Duration(seconds: 10);  
    await _player.seek(newPosition.compareTo(Duration.zero) > 0 
      ? newPosition 
      : Duration.zero);  //0 dan küçük mü koıntrolü
  }
} 
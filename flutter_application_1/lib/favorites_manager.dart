import 'dart:convert';  
import 'package:shared_preferences/shared_preferences.dart';  

class FavoritesManager {
  static const String _favoritesKey = 'favorites';  
  
  // favorileri getir
  Future<List<Map<String, dynamic>>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();  
    final jsonString = prefs.getString(_favoritesKey);  // Kaydedilmiş favori listesini string olarak alır
    
    if (jsonString == null || jsonString.isEmpty) {
      return [];  //veri yoksa boş liste döndür
    }
    
    try {
      //json'ı map şekline dönüştür
      final List<dynamic> decoded = json.decode(jsonString);  
      return decoded.cast<Map<String, dynamic>>();  
    } catch (e) {
      print('Error parsing favorites: $e');  
      return [];  
    }
  }
  
  // şarkı favorilerde mi kontrolü
  Future<bool> isFavorite(Map<String, dynamic> track) async {
    final favorites = await getFavorites();  
    return favorites.any((favorite) => favorite['id'] == track['id']); 
  }
  
  // Favorilere şarkı ekle
  Future<void> addToFavorites(Map<String, dynamic> track) async {
    final prefs = await SharedPreferences.getInstance(); 
    final favorites = await getFavorites(); 
    if (await isFavorite(track)) {    // Şarkı zaten favorilerde ise ekleme
      return;  
    }
    favorites.add(track);   
    await prefs.setString(_favoritesKey, json.encode(favorites));  // Güncellenmiş listeyi kaydeder
  }
  
  /// Favorilerden şarkı çıkar
  Future<void> removeFromFavorites(Map<String, dynamic> track) async {
    final prefs = await SharedPreferences.getInstance();  
    final favorites = await getFavorites();  
    favorites.removeWhere((favorite) => favorite['id'] == track['id']);  
    await prefs.setString(_favoritesKey, json.encode(favorites));  
  }
  Future<void> clearFavorites() async {
    final prefs = await SharedPreferences.getInstance();  
    await prefs.remove(_favoritesKey);  
  }
  
  // Favorilerden ekle - çıkartma durumunu gerçekleştir
  Future<bool> toggleFavorite(Map<String, dynamic> track) async {
    if (await isFavorite(track)) {
      await removeFromFavorites(track);  
      return false;  
    } else {
      await addToFavorites(track);  
      return true;  
    }
  }
} 
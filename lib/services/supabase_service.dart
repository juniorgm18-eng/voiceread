import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SupabaseService {
  final String _url = 'https://YOUR_PROJECT.supabase.co';
  final String _key = 'YOUR_ANON_KEY';
  
  final Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'apikey': '',
    'Authorization': '',
  };

  void configure({required String url, required String anonKey}) {
    _headers['apikey'] = anonKey;
    _headers['Authorization'] = 'Bearer $anonKey';
  }

  Future<List<Map<String, dynamic>>> getBooks(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$_url/rest/v1/books?user_id=eq.$userId'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching books: $e');
      return [];
    }
  }

  Future<bool> saveBook(Map<String, dynamic> book) async {
    try {
      final response = await http.post(
        Uri.parse('$_url/rest/v1/books'),
        headers: _headers,
        body: json.encode(book),
      );
      return response.statusCode == 201;
    } catch (e) {
      debugPrint('Error saving book: $e');
      return false;
    }
  }

  Future<bool> updateBookProgress(String bookId, int currentPage) async {
    try {
      final response = await http.patch(
        Uri.parse('$_url/rest/v1/books?id=eq.$bookId'),
        headers: _headers,
        body: json.encode({'current_page': currentPage}),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating progress: $e');
      return false;
    }
  }

  Future<bool> syncUserData(String userId, Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('$_url/rest/v1/user_data'),
        headers: _headers,
        body: json.encode({
          'user_id': userId,
          'data': json.encode(data),
          'updated_at': DateTime.now().toIso8601String(),
        }),
      );
      return response.statusCode == 201;
    } catch (e) {
      debugPrint('Error syncing data: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$_url/rest/v1/user_data?user_id=eq.$userId'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        List data = json.decode(response.body);
        if (data.isNotEmpty) {
          return data.first;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user data: $e');
      return null;
    }
  }
}

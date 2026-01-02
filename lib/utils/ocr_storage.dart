import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class OCRStorage {
  static const String _keyOCRHistory = 'ocr_history';

  // Save OCR result with timestamp
  static Future<void> saveOCRResult(String text, String source) async {
    if (text.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final history = await getOCRHistory();

    final newEntry = {
      'text': text,
      'source': source, // 'camera', 'upload', or 'realtime'
      'timestamp': DateTime.now().toIso8601String(),
    };

    history.insert(0, newEntry); // Add to beginning of list

    // Keep only last 100 entries
    if (history.length > 100) {
      history.removeRange(100, history.length);
    }

    final jsonString = jsonEncode(history);
    await prefs.setString(_keyOCRHistory, jsonString);
  }

  // Get all OCR history
  static Future<List<Map<String, dynamic>>> getOCRHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyOCRHistory);

    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      return [];
    }
  }

  // Clear all history
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyOCRHistory);
  }

  // Delete a specific entry
  static Future<void> deleteEntry(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await getOCRHistory();

    if (index >= 0 && index < history.length) {
      history.removeAt(index);
      final jsonString = jsonEncode(history);
      await prefs.setString(_keyOCRHistory, jsonString);
    }
  }

  // Get history count
  static Future<int> getHistoryCount() async {
    final history = await getOCRHistory();
    return history.length;
  }

  // Search history by text
  static Future<List<Map<String, dynamic>>> searchHistory(String query) async {
    final history = await getOCRHistory();
    if (query.isEmpty) return history;

    return history.where((entry) {
      final text = entry['text'].toString().toLowerCase();
      return text.contains(query.toLowerCase());
    }).toList();
  }
}

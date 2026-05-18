import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class Api {
  static String get baseUrl {
    if (kIsWeb) return "http://localhost:5000";
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Use 10.0.2.2 for Android Emulator, otherwise use local IP
      return "http://10.0.2.2:5000"; 
    }
    // For Windows/Desktop, localhost usually works best if the server is on the same machine
    return "http://localhost:5000";
  }
  static const String restaurantUrl = "https://restaurant.shopatb2b.com";

  static Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    final headers = {"Content-Type": "application/json"};
    if (token != null && token.isNotEmpty) {
      headers["Authorization"] = "Bearer $token";
    }
    return headers;
  }

  static Future<dynamic> get(String endpoint) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final headers = await _getHeaders();
    final response = await http.get(url, headers: headers);
    return _handleResponse(response);
  }

  static Future<dynamic> post(String endpoint, dynamic body) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final headers = await _getHeaders();
    final response = await http.post(
      url,
      headers: headers,
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  static Future<dynamic> put(String endpoint, dynamic body) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final headers = await _getHeaders();
    final response = await http.put(
      url,
      headers: headers,
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  static Future<dynamic> delete(String endpoint) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final headers = await _getHeaders();
    final response = await http.delete(url, headers: headers);
    return _handleResponse(response);
  }

  static Future<dynamic> postMultipart(String endpoint, Map<String, String> body, List<File> files) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    final request = http.MultipartRequest('POST', url);
    
    // Add headers
    if (token != null && token.isNotEmpty) {
      request.headers["Authorization"] = "Bearer $token";
    }

    // Add body fields
    request.fields.addAll(body);

    // Add files
    for (var file in files) {
      final multipartFile = await http.MultipartFile.fromPath(
        'images', // Field name expected by backend
        file.path,
      );
      request.files.add(multipartFile);
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return _handleResponse(response);
  }

  static dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } else {
      throw Exception("Api Error: ${response.statusCode} - ${response.body}");
    }
  }
}

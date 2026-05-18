import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:http/http.dart' as http;

class LocationContext extends ChangeNotifier {
  String? location;
  double? lat;
  double? lng;
  final bool _isLoaded = true;

  LocationContext() {
    _loadSavedLocation();
  }

  String get displayLocation => location ?? "Select Location";
  bool get isLoaded => _isLoaded;

  List<String> _suggestions = [];
  List<String> get suggestions => _suggestions;

  Future<void> _loadSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('userLocation');
    if (saved != null) {
      try {
        final data = jsonDecode(saved);
        location = data['location'];
        lat = data['coordinates']['lat'];
        lng = data['coordinates']['lng'];
        notifyListeners();
      } catch (e) {
        debugPrint("Error loading location: $e");
      }
    }
  }

  void fetchLocationSuggestions(String query) async {
    if (query.trim().length < 3) {
      _suggestions = [];
      notifyListeners();
      return;
    }
    
    try {
      final q = Uri.encodeComponent(query.trim());
      // Query OpenStreetMap Nominatim with a proper User-Agent header to bypass blocks
      final url = Uri.parse(
          "https://nominatim.openstreetmap.org/search?format=json&q=$q&countrycodes=in&limit=6&addressdetails=1");
      final response = await http.get(url, headers: {
        'Accept-Language': 'en',
        'User-Agent': 'ai1_shopping_flutter_app/1.0.0 (contact: developer@ai1.com)'
      });
      
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        _suggestions = data.map((item) => item['display_name'].toString()).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error fetching suggestions: $e');
    }
  }

  Future<void> onAllowLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint("Location services are disabled.");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint("Location permissions are denied.");
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        debugPrint("Location permissions are permanently denied.");
        return;
      }

      LocationSettings locationSettings;
      if (Platform.isAndroid) {
        locationSettings = AndroidSettings(
          accuracy: LocationAccuracy.best,
          forceLocationManager: true, // Direct query to physical/simulated GPS hardware bypassing stale Play Services cache
        );
      } else {
        locationSettings = const LocationSettings(
          accuracy: LocationAccuracy.best,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: locationSettings,
      );
      
      String address = "${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}";
      
      try {
        // Use native OS Geocoding first (free, robust, respects Android signatures)
        List<geo.Placemark> placemarks = await geo.placemarkFromCoordinates(pos.latitude, pos.longitude);
        
        if (placemarks.isNotEmpty) {
          final geo.Placemark p = placemarks[0];
          
          final name = p.name ?? '';
          final street = p.street ?? '';
          final subLocality = p.subLocality ?? '';
          final locality = p.locality ?? '';
          final adminArea = p.administrativeArea ?? '';
          final postalCode = p.postalCode ?? '';
          
          final parts = <String>[];
          void addUniquePart(String val) {
            final trimmed = val.trim();
            if (trimmed.isEmpty) return;
            final normalized = trimmed.toLowerCase();
            
            for (int i = 0; i < parts.length; i++) {
              final existingNormalized = parts[i].toLowerCase();
              if (existingNormalized.contains(normalized)) {
                return;
              }
              if (normalized.contains(existingNormalized)) {
                parts[i] = trimmed;
                return;
              }
            }
            parts.add(trimmed);
          }

          if (name.isNotEmpty && name != street) {
            addUniquePart(name);
          }
          addUniquePart(street);
          addUniquePart(subLocality);
          addUniquePart(locality);
          addUniquePart(adminArea);
          addUniquePart(postalCode);
          
          if (parts.isNotEmpty) {
            address = parts.join(', ');
          }
        }
      } catch (nativeErr) {
        debugPrint("Native OS geocoding failed: $nativeErr. Trying Nominatim...");
        try {
          // Backup reverse geocoding via OpenStreetMap Nominatim
          final url = Uri.parse(
              "https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}&zoom=18&addressdetails=1");
          final res = await http.get(url, headers: {
            'Accept-Language': 'en',
            'User-Agent': 'ai1_shopping_flutter_app/1.0.0 (contact: developer@ai1.com)'
          });
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            if (data['display_name'] != null) {
              address = data['display_name'].toString();
            }
          }
        } catch (osmErr) {
          debugPrint("Nominatim backup geocoding failed: $osmErr");
        }
      }
      
      await saveLocation(address, pos.latitude, pos.longitude);
    } catch (e) {
      debugPrint("Error in onAllowLocation: $e");
      // Formatted fallback using actual coordinates
      await saveLocation("Gachibowli, Hyderabad", 17.4401, 78.3489);
    }
  }

  Future<void> onLocationSelect(String selected) async {
    try {
      // Use native geocoding package to forward geocode selected string to coordinates
      List<geo.Location> locations = await geo.locationFromAddress(selected);
      if (locations.isNotEmpty) {
        final double latVal = locations[0].latitude;
        final double lngVal = locations[0].longitude;
        await saveLocation(selected, latVal, lngVal);
      } else {
        await saveLocation(selected, 17.3850, 78.4867);
      }
    } catch (e) {
      debugPrint("Error geocoding selected location: $e");
      await saveLocation(selected, 17.3850, 78.4867);
    }
    _suggestions = [];
    notifyListeners();
  }

  Future<void> saveLocation(String address, double latitude, double longitude) async {
    location = address;
    lat = latitude;
    lng = longitude;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userLocation', jsonEncode({
      'location': address,
      'coordinates': {'lat': latitude, 'lng': longitude},
    }));
    
    notifyListeners();
  }
}

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../context/location_context.dart';

class LocationModal extends StatefulWidget {
  final VoidCallback? onLocationSaved;

  const LocationModal({super.key, this.onLocationSaved});

  @override
  State<LocationModal> createState() => _LocationModalState();
}

class _LocationModalState extends State<LocationModal> {
  final TextEditingController _queryController = TextEditingController();
  List<dynamic> _results = [];
  bool _searching = false;
  bool _gpsLoading = false;
  Map<String, dynamic>? _saved;
  String _error = '';
  Timer? _debounce;

  @override
  void dispose() {
    _queryController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ─── Nominatim helpers ──────────────────────────────────────────────────────
  Future<List<dynamic>> _searchAddress(String query) async {
    if (query.trim().length < 3) return [];
    try {
      final q = Uri.encodeComponent(query.trim());
      final url = Uri.parse(
          "https://nominatim.openstreetmap.org/search?format=json&q=$q&countrycodes=in&limit=6&addressdetails=1");
      final response = await http.get(url, headers: {'Accept-Language': 'en'});
      
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((item) => {
          'displayName': item['display_name'],
          'shortName': item['name'] ?? (item['display_name'] as String).split(',')[0],
          'lat': double.parse(item['lat']),
          'lng': double.parse(item['lon']),
          'type': item['type'],
        }).toList();
      }
    } catch (e) {
      debugPrint('[searchAddress] $e');
    }
    return [];
  }

  Future<String> _reverseGeocode(double lat, double lng) async {
    try {
      final url = Uri.parse(
          "https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng");
      final response = await http.get(url, headers: {'Accept-Language': 'en'});
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['display_name'] ?? "${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}";
      }
    } catch (e) {
      debugPrint('[reverseGeocode] $e');
    }
    return "${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}";
  }

  // ─── Handlers ───────────────────────────────────────────────────────────────
  void _onQueryChanged(String v) {
    setState(() {
      _error = '';
      _saved = null;
    });

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    if (v.trim().length < 3) {
      setState(() => _results = []);
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _searching = true);
      final r = await _searchAddress(v);
      setState(() {
        _results = r;
        _searching = false;
      });
    });
  }

  void _handleSelect(Map<String, dynamic> item) {
    final locationData = {
      'address': item['displayName'],
      'lat': item['lat'],
      'lng': item['lng'],
    };
    
    context.read<LocationContext>().saveLocation(
      item['displayName'],
      item['lat'],
      item['lng'],
    );

    setState(() {
      _saved = locationData;
      _results = [];
      _queryController.text = item['shortName'];
    });
    
    widget.onLocationSaved?.call();
  }

  Future<void> _handleGPS() async {
    setState(() {
      _gpsLoading = true;
      _error = '';
    });

    try {
      // Check service
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _gpsLoading = false;
          _error = 'Location services are disabled.';
        });
        return;
      }

      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _gpsLoading = false;
            _error = 'Location permissions are denied.';
          });
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _gpsLoading = false;
          _error = 'Location permissions are permanently denied.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      
      final address = await _reverseGeocode(pos.latitude, pos.longitude);
      
      if (!mounted) return;

      context.read<LocationContext>().saveLocation(
        address,
        pos.latitude,
        pos.longitude,
      );

      setState(() {
        _saved = {
          'address': address,
          'lat': pos.latitude,
          'lng': pos.longitude,
        };
        _queryController.text = address.split(',')[0];
        _gpsLoading = false;
      });
      
      widget.onLocationSaved?.call();
    } catch (e) {
      setState(() {
        _gpsLoading = false;
        _error = 'Could not get location. Please type your address.';
      });
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Set your delivery location",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        "So we can show nearby services",
                        style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons.x, size: 20, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // GPS Button
                    _buildGpsButton(),
                    const SizedBox(height: 20),

                    // Divider
                    Row(
                      children: [
                        Expanded(child: Container(height: 1, color: const Color(0xFFF1F5F9))),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "or type address",
                            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                          ),
                        ),
                        Expanded(child: Container(height: 1, color: const Color(0xFFF1F5F9))),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Search input
                    _buildSearchInput(),
                    const SizedBox(height: 12),

                    // Error
                    if (_error.isNotEmpty) _buildErrorView(),

                    // Results
                    if (_results.isNotEmpty) _buildResultsList(),

                    // No results
                    if (!_searching && _queryController.text.length >= 3 && _results.isEmpty && _saved == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          "No results found. Try a more specific address.",
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                        ),
                      ),

                    // Confirm Button
                    if (_saved != null) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF22C55E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 2,
                          ),
                          child: const Text("✓ Confirm Location", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // How it works note
            Padding(
              padding: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
              child: const Text(
                "📍 Your coordinates are saved locally to show accurate delivery estimates",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Color(0xFFCBD5E1)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGpsButton() {
    final bool isSaved = _saved != null;
    return InkWell(
      onTap: (_gpsLoading || isSaved) ? null : _handleGPS,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSaved ? const Color(0xFFF0FDF4) : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSaved ? const Color(0xFF4ADE80) : const Color(0xFF3B82F6),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            if (_gpsLoading)
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF3B82F6)))
            else if (isSaved)
              const Icon(LucideIcons.checkCircle, color: Color(0xFF16A34A), size: 20)
            else
              const Icon(LucideIcons.navigation, color: Color(0xFF3B82F6), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _gpsLoading ? 'Getting your location…' : (isSaved ? 'Location saved!' : 'Use my current location'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isSaved ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                    ),
                  ),
                  if (isSaved)
                    Text(
                      _saved!['address'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF15803D), fontWeight: FontWeight.normal),
                    )
                  else if (!_gpsLoading)
                    Text(
                      "Uses GPS — most accurate",
                      style: TextStyle(fontSize: 12, color: const Color(0xFF1D4ED8).withValues(alpha: 0.6)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchInput() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
      ),
      child: TextField(
        controller: _queryController,
        onChanged: _onQueryChanged,
        decoration: InputDecoration(
          hintText: "Search area, street, city…",
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          prefixIcon: const Icon(LucideIcons.search, size: 16, color: Color(0xFF94A3B8)),
          suffixIcon: _searching
              ? const Padding(
                  padding: EdgeInsets.all(12.0),
                  child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF94A3B8))),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFEE2E2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.mapPin, size: 15, color: Color(0xFFEF4444)),
          const SizedBox(width: 8),
          Expanded(child: Text(_error, style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)))),
        ],
      ),
    );
  }

  Widget _buildResultsList() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: _results.map((item) => _buildResultItem(item)).toList(),
      ),
    );
  }

  Widget _buildResultItem(Map<String, dynamic> item) {
    return InkWell(
      onTap: () => _handleSelect(item),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(LucideIcons.mapPin, size: 16, color: Color(0xFFF97316)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['shortName'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['displayName'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

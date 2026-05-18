import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/customer_address.dart';

class CheckoutUtils {
  static const String currentLocationId = "current-location";

  // ------------------- Currency Helper -------------------
  static String formatCurrency(dynamic amount, String currency) {
    if (amount == null) return "";
    final n = (amount is num) ? amount : double.tryParse(amount.toString()) ?? 0.0;
    final symbol = currency == "USD" ? "\$" : "₹";
    final formatter = NumberFormat.currency(symbol: symbol, decimalDigits: 2);
    return formatter.format(n);
  }

  // ------------------- Pharmacy Helper -------------------
  static bool isPharmacyCartItem(Map<String, dynamic>? item) {
    final unit = item?['sellUnit']?.toString().toUpperCase();
    return ["PCS", "STRP"].contains(unit);
  }

  static double calculateLoosePrice(double basePrice, int quantity) {
    return (basePrice * quantity) / 1000;
  }

  static String getQuantityLabel(int value, String? unit) {
    final normalizedUnit = (unit ?? "").toLowerCase();
    if (["ltr", "liter", "l", "ml"].contains(normalizedUnit)) {
      return value >= 1000 ? "${(value / 1000).toStringAsFixed(1)} L" : "$value ml";
    }
    return value >= 1000 ? "${(value / 1000).toStringAsFixed(1)} kg" : "$value g";
  }

  static String formatRupees(dynamic value) {
    final n = (value is num) ? value : double.tryParse(value.toString()) ?? 0.0;
    final formatter = NumberFormat.currency(symbol: "₹", locale: "en_IN", decimalDigits: 0);
    return formatter.format(n);
  }

  static String resolveBusinessType(dynamic value) {
    final type = value.toString().toLowerCase().trim();
    if (type.isEmpty) return "";
    if (["restaurant", "food", "foods", "hotel", "hotels", "cafe", "cafes"].contains(type)) return "restaurant";
    if (["pharmacy", "medicine", "medicines", "medical", "medicals"].contains(type)) return "pharmacy";
    if (["grocery", "groceries", "kirana"].contains(type)) return "grocery";
    if (["cloth", "clothing", "fashion", "apparel"].contains(type)) return "cloth";
    return type;
  }



  // ------------------- Currency Resolver -------------------
  static String getItemCurrency(Map<String, dynamic>? item, Map<String, dynamic>? cart) {
    if (item?['currency'] == "USD" || item?['currency'] == "INR") {
      return item!['currency'];
    }

    final resId = cart?['restaurantId'];
    final country = item?['country'] ??
        (resId is Map ? resId['country'] : null) ??
        cart?['restaurantCountry'] ??
        cart?['country'] ??
        "India";

    final c = country.toString().toLowerCase().trim();

    const usNames = [
      "us", "usa", "u.s.", "u.s.a", "america", "american", 
      "united states", "united states of america"
    ];

    if (usNames.contains(c)) return "USD";
    return "INR";
  }

  // ------------------- Address Helpers -------------------
  static Map<String, String> splitStreet(String? streetValue) {
    if (streetValue == null || streetValue.isEmpty) return {"dno": "", "street": ""};
    final parts = streetValue.split(",");
    final dno = parts.first.trim();
    final street = parts.length > 1 ? parts.sublist(1).join(",").trim() : "";
    return {"dno": dno, "street": street};
  }

  static bool isCurrentLocationAddress(CustomerAddress? address) {
    if (address == null) return false;
    return address.isCurrentLocation || address.id == currentLocationId;
  }

  static CustomerAddress parseGoogleAddressComponents(List<dynamic> components, String formatted, double lat, double lng) {
    String get(String type) {
      final comp = components.firstWhere((c) => (c['types'] as List).contains(type), orElse: () => null);
      return comp?['long_name'] ?? "";
    }

    final route = get("route");
    final streetNumber = get("street_number");
    final locality = get("locality").isNotEmpty ? get("locality") : (get("sublocality").isNotEmpty ? get("sublocality") : get("administrative_area_level_2"));

    return CustomerAddress(
      id: currentLocationId,
      isCurrentLocation: true,
      street: [streetNumber, route].where((s) => s.isNotEmpty).join(" ").trim().isNotEmpty 
          ? [streetNumber, route].where((s) => s.isNotEmpty).join(" ").trim() 
          : formatted,
      city: locality,
      state: get("administrative_area_level_1"),
      pincode: get("postal_code"),
      country: get("country").isNotEmpty ? get("country") : "India",
      formattedAddress: formatted,
      latitude: lat,
      longitude: lng,
    );
  }

  static Future<CustomerAddress?> resolveCurrentLocationAddress(dynamic user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Check saved current location detail
      final savedRaw = prefs.getString("currentLocationAddress");
      Map<String, dynamic>? savedAddress;
      if (savedRaw != null) savedAddress = jsonDecode(savedRaw);

      Position position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (e) {
        // Fallback to coordinates in saved address or context if GPS fails
        if (savedAddress != null && savedAddress['latitude'] != null) {
          return CustomerAddress.fromJson(savedAddress);
        }
        rethrow;
      }

      final List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      final Placemark place = placemarks.first;
      
      final formatted = "${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea} ${place.postalCode}, ${place.country}";

      final currentLocation = CustomerAddress(
        id: currentLocationId,
        isCurrentLocation: true,
        fullName: (user?['username'] ?? user?['name'] ?? "Customer").toString().trim(),
        phone: (user?['phone'] ?? "").toString().replaceFirst(RegExp(r'^\+91'), '').trim(),
        street: place.street ?? formatted,
        city: place.locality ?? "",
        state: place.administrativeArea ?? "",
        pincode: place.postalCode ?? "",
        country: place.country ?? "India",
        label: "CURRENT LOCATION",
        formattedAddress: formatted,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      await prefs.setString("currentLocationAddress", jsonEncode(currentLocation.toJson()));
      return currentLocation;
    } catch (e) {
      debugPrint("Resolve Location Error: $e");
      return null;
    }
  }

  static Map<String, dynamic>? buildCustomerAddressPayload(CustomerAddress? address, dynamic user) {
    if (address == null) return null;

    return {
      "fullName": (address.fullName ?? user?['username'] ?? user?['name'] ?? "Customer").toString().trim(),
      "street": (address.street ?? address.formattedAddress ?? "").toString().trim(),
      "city": (address.city ?? "").toString().trim(),
      "state": (address.state ?? "").toString().trim(),
      "pincode": (address.pincode ?? "").toString().trim(),
      "country": (address.country ?? "India").toString().trim(),
      "phone": (address.phone ?? user?['phone'] ?? "").toString().replaceFirst(RegExp(r'^\+91'), '').trim(),
      "latitude": address.latitude,
      "longitude": address.longitude,
    };
  }

  // ------------------- Pricing Helpers -------------------
  static Map<String, dynamic> computePricingFromFields(Map<String, dynamic> fields) {
    final total = (fields['totalPrice'] ?? fields['price'] ?? 0.0).toDouble();
    
    if ((fields['salePrice'] ?? 0.0) > 0) {
      final effective = (fields['salePrice']).toDouble();
      final discountAmount = (total - effective).clamp(0.0, double.infinity);
      final discountPct = total > 0 ? ((discountAmount / total) * 100).round() : 0;
      return {"effective": effective, "total": total, "discountPct": discountPct, "hasDiscount": discountAmount > 0};
    }
    
    if (fields['currentPrice'] != null) {
      final effective = (fields['currentPrice']).toDouble();
      final discountAmount = (total - effective).clamp(0.0, double.infinity);
      final discountPct = total > 0 ? ((discountAmount / total) * 100).round() : 0;
      return {"effective": effective, "total": total, "discountPct": discountPct, "hasDiscount": discountAmount > 0};
    }

    if ((fields['discountPercentage'] ?? 0.0) > 0 && total > 0) {
      final pct = (fields['discountPercentage']).toDouble();
      final effective = total - (total * pct / 100);
      return {"effective": effective, "total": total, "discountPct": pct.round(), "hasDiscount": true};
    }

    return {"effective": total, "total": total, "discountPct": 0, "hasDiscount": false};
  }

  static String getUnitDisplay(String? unit) {
    final u = (unit ?? "").toLowerCase();
    if (["ltr", "liter", "l"].contains(u)) return "/ liter";
    if (["kg", "g", "gram"].contains(u)) return "/ kg";
    return "";
  }

  static final RegExp _usCountryRegExp = RegExp(r'\bunited states\b|\busa\b|\bu\.s\.a\b|\bu\.s\b|\bus\b|\bamerican\b|\bamerica\b');

  static bool isUSCountry(String? value) {
    final n = (value ?? "").trim().toLowerCase();
    if (n.isEmpty) return false;
    const matches = ["us", "usa", "u.s.", "u.s.a", "america", "american", "united states", "united states of america"];
    if (matches.contains(n)) return true;
    return _usCountryRegExp.hasMatch(n);
  }

  static bool? isStoreOpenByTime(Map<String, dynamic>? operatingHours) {
    if (operatingHours == null) return null;
    final openTime = operatingHours['openTime']?.toString();
    final closeTime = operatingHours['closeTime']?.toString();
    if (openTime == null || closeTime == null) return null;

    final now = DateTime.now();
    final currentTime = now.hour * 60 + now.minute;

    final openParts = openTime.split(":").map(int.tryParse).toList();
    final openMinutes = (openParts[0] ?? 0) * 60 + (openParts.length > 1 ? (openParts[1] ?? 0) : 0);

    final closeParts = closeTime.split(":").map(int.tryParse).toList();
    final closeMinutes = (closeParts[0] ?? 0) * 60 + (closeParts.length > 1 ? (closeParts[1] ?? 0) : 0);

    if (closeMinutes > openMinutes) {
      return currentTime >= openMinutes && currentTime < closeMinutes;
    }
    return currentTime >= openMinutes || currentTime < closeMinutes;
  }
}

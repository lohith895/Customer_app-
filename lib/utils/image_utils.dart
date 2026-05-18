import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:convert';
import '../api/api.dart';

class ImageUtils {
  // Category-based fallback images for medicine and food categories
  static const Map<String, String> categoryImageMap = {
    // Pharmacy/Medicine
    'ayurvedic': 'uploads/category-pharmacy.jpg',
    'diabetes': 'uploads/category-pharmacy.jpg',
    'heart': 'uploads/category-pharmacy.jpg',
    'vitamin': 'uploads/category-pharmacy.jpg',
    'supplement': 'uploads/category-pharmacy.jpg',
    'personal': 'uploads/category-pharmacy.jpg',
    'otc': 'uploads/category-pharmacy.jpg',
    'medicine': 'uploads/category-pharmacy.jpg',
    'pharmacy': 'uploads/category-pharmacy.jpg',

    // Food/Restaurant
    'vada': 'uploads/category-restaurant.jpeg',
    'idly': 'uploads/category-restaurant.jpeg',
    'dosa': 'uploads/category-restaurant.jpeg',
    'biryani': 'uploads/category-restaurant.jpeg',
    'curry': 'uploads/category-restaurant.jpeg',
    'bread': 'uploads/category-restaurant.jpeg',
    'rice': 'uploads/category-restaurant.jpeg',
    'appetizer': 'uploads/category-restaurant.jpeg',
    'dessert': 'uploads/category-restaurant.jpeg',
    'beverage': 'uploads/category-restaurant.jpeg',
    'snack': 'uploads/category-restaurant.jpeg',
  };

  static const Map<String, String> businessTypeFallback = {
    'pharmacy': 'uploads/category-pharmacy.jpg',
    'medicine': 'uploads/category-pharmacy.jpg',
    'restaurant': 'uploads/category-restaurant.jpeg',
    'food': 'uploads/category-restaurant.jpeg',
    'grocery': 'uploads/category-grocery.jpeg',
    'cloth': 'uploads/category-clothing.jpeg',
  };

  /// Get fallback image URL based on category or business type
  static String? getFallbackImage({String? category, String? businessType}) {
    if (category != null) {
      final catLower = category.toLowerCase().trim();
      // Check for exact or partial matches in category map
      for (final key in categoryImageMap.keys) {
        if (catLower.contains(key) || key.contains(catLower)) {
          return categoryImageMap[key];
        }
      }
    }

    if (businessType != null) {
      final typeLower = businessType.toLowerCase().trim();
      return businessTypeFallback[typeLower] ?? businessTypeFallback['grocery'];
    }

    return businessTypeFallback['grocery'];
  }

  /// Extracts the most likely image URL from a backend object Map
  static String? extractImageUrl(dynamic data) {
    if (data == null || data is! Map) return null;

    final fields = [
      'photos',
      'imageUrl',
      'image',
      'photo',
      'profile',
      'thumbnail',
      'logo',
      'productImage',
      'gallery',
      'mainImage',
      'src',
      'picture',
      'icon'
    ];

    bool isValidString(dynamic v) {
      if (v == null) return false;
      final s = v.toString().trim();
      if (s.isEmpty || s == "null" || s == "undefined" || s == "[]" || s == "[ ]" || s == "{}") return false;
      return true;
    }

    dynamic tryParseJson(dynamic v) {
      if (v is String && (v.startsWith('[') || v.startsWith('{'))) {
        try {
          return jsonDecode(v);
        } catch (_) {
          return v;
        }
      }
      return v;
    }

    // 1. Prioritize CloudFront, http, or base64 URLs across all common fields
    for (var field in fields) {
      var val = tryParseJson(data[field]);
      if (val is List) {
        for (var item in val) {
          if (isValidString(item)) {
            final str = item.toString().trim();
            if (str.startsWith('http') || str.startsWith('data:image') || str.contains(';base64,')) {
              return str;
            }
          }
        }
      } else if (isValidString(val)) {
        final str = val.toString().trim();
        if (str.startsWith('http') || str.startsWith('data:image') || str.contains(';base64,')) {
          return str;
        }
      }
    }

    // Check nested 'images' object (used by business/restaurant models)
    if (data['images'] != null) {
      final imagesMap = tryParseJson(data['images']);
      if (imagesMap is Map) {
        for (var field in fields) {
          final val = imagesMap[field];
          if (isValidString(val)) {
            final str = val.toString().trim();
            if (str.startsWith('http') || str.startsWith('data:image') || str.contains(';base64,')) {
              return str;
            }
          }
        }
      }
    }

    // 2. Fallback to any valid path, prioritizing photos array
    for (var field in fields) {
      var val = tryParseJson(data[field]);
      if (val is List && val.isNotEmpty) {
        if (isValidString(val[0])) {
          return val[0].toString().trim();
        }
      } else if (isValidString(val)) {
        return val.toString().trim();
      }
    }

    if (data['images'] != null) {
      final imagesMap = tryParseJson(data['images']);
      if (imagesMap is Map) {
        for (var field in fields) {
          final val = imagesMap[field];
          if (isValidString(val)) {
            return val.toString().trim();
          }
        }
      }
    }

    return null;
  }

  static Widget buildImage(
    String? path, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Color? color,
    BlendMode? colorBlendMode,
    Widget? errorWidget,
    String? categoryFallback,
    String? businessTypeFallback,
  }) {
    if (path == null || path.isEmpty) {
      // Try category-based fallback first
      final fallbackUrl = getFallbackImage(
        category: categoryFallback,
        businessType: businessTypeFallback,
      );

      if (fallbackUrl != null) {
        return Image.network(
          fallbackUrl,
          width: width,
          height: height,
          fit: fit,
          color: color,
          colorBlendMode: colorBlendMode,
          errorBuilder: (context, error, stackTrace) =>
              errorWidget ?? _defaultErrorWidget(width, height),
        );
      }

      return errorWidget ?? _defaultErrorWidget(width, height);
    }

    String finalPath = path.trim();

    // Fix backend bug where S3 URL is prepended to a base64 string
    if (finalPath.contains('data:image') || finalPath.contains(';base64,')) {
      final idx = finalPath.indexOf('data:image');
      if (idx != -1) finalPath = finalPath.substring(idx);
    }

    if (finalPath.startsWith('data:image') || finalPath.contains(';base64,')) {
      try {
        final parts = finalPath.split(',');
        if (parts.length > 1) {
          String base64Str = parts.last.replaceAll(RegExp(r'\s+'), '');
          // Add padding if necessary
          final padding = base64Str.length % 4;
          if (padding > 0) {
            base64Str += '=' * (4 - padding);
          }
          return Image.memory(
            base64Decode(base64Str),
            width: width,
            height: height,
            fit: fit,
            color: color,
            colorBlendMode: colorBlendMode,
            errorBuilder: (context, error, stackTrace) =>
                errorWidget ?? _defaultErrorWidget(width, height),
          );
        }
      } catch (e) {
        debugPrint("Base64 decode error: $e");
        return errorWidget ?? _defaultErrorWidget(width, height);
      }
      return errorWidget ?? _defaultErrorWidget(width, height);
    }

    // Handle hostname redirection for Android emulators
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      finalPath = finalPath.replaceAll('localhost', '10.0.2.2');
      finalPath = finalPath.replaceAll('127.0.0.1', '10.0.2.2');
    }

    if (finalPath.startsWith('http')) {
      return Image.network(
        finalPath,
        width: width,
        height: height,
        fit: fit,
        color: color,
        colorBlendMode: colorBlendMode,
        errorBuilder: (context, error, stackTrace) {
          // If it's a DNS/Socket error for S3, silently try the backend proxy to bypass emulator DNS issues
          if (finalPath.contains('amazonaws.com') && error.toString().contains('SocketException')) {
            final proxyUrl = "${Api.baseUrl}/api/images/proxy?url=${Uri.encodeComponent(finalPath)}";
            return Image.network(
              proxyUrl,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (c, e, s) => errorWidget ?? _defaultErrorWidget(width, height),
            );
          }

          // Try category-based fallback
          final fallbackUrl = getFallbackImage(
            category: categoryFallback,
            businessType: businessTypeFallback,
          );
          if (fallbackUrl != null && fallbackUrl != finalPath) {
            return Image.network(
              fallbackUrl,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (c, e, s) =>
                  errorWidget ?? _defaultErrorWidget(width, height),
            );
          }
          return errorWidget ?? _defaultErrorWidget(width, height);
        },
      );
    }

    if (finalPath.startsWith('assets/') ||
        finalPath.startsWith('lib/assets/')) {
      return _buildAssetImage(
          finalPath, width, height, fit, color, colorBlendMode, errorWidget);
    }

    // Treat as backend path
    String backendUrl = Api.baseUrl;

    // S3 Support based on .env
    const String s3Bucket = "client-images-b2b";
    const String s3Region = "us-east-1";
    const String s3BaseUrl = "https://$s3Bucket.s3.$s3Region.amazonaws.com";

    String fullPath = finalPath;
    if (fullPath.startsWith('uploads/')) {
      fullPath = "$backendUrl/$fullPath";
    } else if (fullPath.startsWith('/')) {
      fullPath = "$backendUrl$fullPath";
    } else {
      // If it has a / but doesn't start with / or uploads/, it's likely an S3 key (e.g. 'menu/abc.jpg')
      if (fullPath.contains('/')) {
        fullPath = "$s3BaseUrl/$fullPath";
      } else if (fullPath.contains('.')) {
        fullPath = "$backendUrl/uploads/$fullPath";
      } else {
        fullPath = "$backendUrl/$fullPath";
      }
    }

    return Image.network(
      fullPath,
      width: width,
      height: height,
      fit: fit,
      color: color,
      colorBlendMode: colorBlendMode,
      errorBuilder: (context, error, stackTrace) {
        // Try S3 fallback if it was a local path
        if (!fullPath.startsWith(s3BaseUrl)) {
          final s3RetryPath = "$s3BaseUrl/$finalPath";
          return Image.network(
            s3RetryPath,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (c, e, s) {
               // Final fallback to category image
               final fallbackUrl = getFallbackImage(
                 category: categoryFallback,
                 businessType: businessTypeFallback,
               );
               if (fallbackUrl != null) {
                 return Image.network(fallbackUrl, width: width, height: height, fit: fit);
               }
               return errorWidget ?? _defaultErrorWidget(width, height);
            }
          );
        }
        return errorWidget ?? _defaultErrorWidget(width, height);
      },
    );
  }

  static Widget _buildAssetImage(
      String path,
      double? width,
      double? height,
      BoxFit fit,
      Color? color,
      BlendMode? colorBlendMode,
      Widget? errorWidget) {
    String assetPath = path;
    if (assetPath.startsWith('/')) {
      assetPath = assetPath.substring(1);
    }

    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      color: color,
      colorBlendMode: colorBlendMode,
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ?? _defaultErrorWidget(width, height);
      },
    );
  }

  static Widget _defaultErrorWidget(double? width, double? height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image, color: Colors.grey),
    );
  }
}

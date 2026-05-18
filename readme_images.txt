# Image Integration Guide - Ai1 Shopping App

This document explains how images are fetched from the database/API and rendered within the Flutter mobile application.

## 1. Data Flow Overview
The application fetches product and store data from the backend via REST API endpoints (e.g., `/api/menu/public/by-business-type`). The response contains image information in various formats:
- **Direct URLs**: S3 bucket links (e.g., `https://client-images-b2b.s3.amazonaws.com/...`).
- **Base64 Strings**: Encoded image data directly in the JSON.
- **Nested Objects**: Images stored inside a `photos` array or an `images` map (e.g., `images.profile`).

## 2. Image Extraction (ImageUtils.extractImageUrl)
To handle the inconsistency in backend data naming, we use a centralized utility:
- **Location**: `lib/utils/image_utils.dart`
- **Logic**: It checks multiple possible fields in order of priority:
  1. `item['image']`
  2. `item['photos'][0]` (if it's an array)
  3. `item['images']['profile']` (for store images)
  4. `item['logo']`

## 3. Rendering Logic (ImageUtils.buildImage)
The `ImageUtils.buildImage` method is the source of truth for displaying images. It includes built-in resilience:

### A. Base64 Handling
If the string starts with `data:image` or appears to be a raw base64 string:
- It strips metadata headers.
- It fixes common malformed base64 issues (removes whitespace, corrects padding).
- It renders using `Image.memory()`.

### B. Network URL Handling
If the string is a standard URL:
- It uses `CachedNetworkImage` or `Image.network()`.
- It includes a `loadingBuilder` to show a progress shimmer.
- It includes an `errorBuilder` to catch 403 (Forbidden) or 404 (Not Found) errors.

### C. Fallback Mechanism
If no valid image is found or the network request fails:
- The app displays a consistent placeholder icon (e.g., `Icons.image` or `Icons.storefront`) with a soft grey background to maintain UI integrity.

## 4. Known Issues & Backend Requirements
- **S3 Permissions**: Some images return a `403 Forbidden` error. This is a backend S3 bucket policy issue and cannot be fixed in the mobile code.
- **Data Normalization**: We recommend the backend always returns a full S3 URL to reduce the processing overhead of base64 decoding on the mobile device.

---
*Created by Antigravity AI Assistant*

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:carousel_slider/carousel_slider.dart';

import '../api/api.dart';
import '../widgets/mobile_navbar.dart';
import '../context/saved_stores_context.dart';
import '../utils/image_utils.dart';
import '../widgets/mobile_bottom_nav.dart';

const double categoryCircleSize = 48;
const double categoryItemMinWidth = 50;
const double categoryLabelWidth = 54;

// =====================================
// REUSABLE COMPONENTS
// =====================================

class StoreCard extends StatelessWidget {
  final Map<String, dynamic> store;
  final VoidCallback onClick;
  final bool isSaved;
  final Function(Map<String, dynamic>) onToggleSave;

  const StoreCard({
    super.key,
    required this.store,
    required this.onClick,
    required this.isSaved,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final img = ImageUtils.extractImageUrl(store); 
    final logo = store['logo'] ?? store['images']?['logo'] ?? img;
    // final rating = store['rating'] ?? (3.5 + (5 - 3.5) * 0.5).toStringAsFixed(1);

    return GestureDetector(
      onTap: onClick,
      child: Container(
        width: 220,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image Area
            Stack(
              children: [
                SizedBox(
                  height: 95,
                  width: double.infinity,
                  child: ImageUtils.buildImage(img, fit: BoxFit.cover, errorWidget: Container(color: Colors.grey.shade100)),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.5)],
                        stops: const [0.5, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: GestureDetector(
                    onTap: () => onToggleSave(store),
                    child: Container(
                      height: 32,
                      width: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        shape: BoxShape.circle,
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))],
                      ),
                      child: Icon(
                        isSaved ? Icons.favorite : Icons.favorite_border,
                        size: 16,
                        color: isSaved ? Colors.redAccent : Colors.grey.shade400,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Content Area
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Store Logo Circle
                  Positioned(
                    top: -28,
                    left: 0,
                    child: Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade100),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                      ),
                      padding: const EdgeInsets.all(4),
                      child: ClipOval(
                        child: ImageUtils.buildImage(logo, fit: BoxFit.cover),
                      ),
                    ),
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),
                      Text(
                        store['name'] ?? store['businessName'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 4),
                      // Address
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(LucideIcons.mapPin, size: 11, color: Colors.orangeAccent),
                          const SizedBox(width: 4),
                          Expanded(
                            child: SizedBox(
                              height: 26,
                              child: Text(
                                store['address'] is Map ? (store['address']['formatted'] ?? '') : (store['address'] ?? 'Address not available'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10, color: Colors.grey, height: 1.2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Action Button
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF20213D),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Visit Store", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            SizedBox(width: 6),
                            Icon(LucideIcons.store, size: 12, color: Colors.orangeAccent),
                          ],
                        ),
                      ),
                    ],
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

class StoreSkeleton extends StatelessWidget {
  const StoreSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 158,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      clipBehavior: Clip.antiAlias,
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          children: [
            Container(height: 80, color: Colors.white),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Container(height: 20, width: double.infinity, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(height: 24, width: double.infinity, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================
// MAIN PAGE
// =====================================

class MobileStoresPage extends StatefulWidget {
  const MobileStoresPage({super.key});

  @override
  State<MobileStoresPage> createState() => _MobileStoresPageState();
}

class _MobileStoresPageState extends State<MobileStoresPage> {
  String activeCategoryKey = "all";
  int currentSlide = 0;
  bool isScrolledCategories = false;
  final ScrollController _scrollController = ScrollController();
  
  // Refs for horizontal scrolling
  final Map<String, ScrollController> _sectionControllers = {
    "All Stores": ScrollController(),
    "Restaurants": ScrollController(),
    "Groceries": ScrollController(),
    "Pharmacies": ScrollController(),
  };

  List<dynamic> stores = [];
  bool isLoading = true;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (mounted) {
        setState(() {
          isScrolledCategories = _scrollController.offset > 50;
        });
      }
    });
    _fetchStores();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    for (var c in _sectionControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchStores() async {
    setState(() => isLoading = true);
    try {
      final res = await Api.get('/api/restaurants/public/all');
      if (mounted) {
        setState(() {
          stores = res is Map ? (res['data'] ?? []) : (res is List ? res : []);
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Failed to fetch stores: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _scrollSection(String categoryName, bool left) {
    final controller = _sectionControllers[categoryName];
    if (controller != null && controller.hasClients) {
      final offset = controller.offset + (left ? -280 : 280);
      controller.animateTo(
        offset.clamp(0.0, controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void handleSearch(String text) {
    setState(() {
      searchQuery = text;
    });
  }

  Map<String, List<dynamic>> getCategorizedStores() {
    final search = searchQuery.toLowerCase();
    List<dynamic> filtered = stores;
    
    if (search.isNotEmpty) {
      filtered = filtered.where((s) => 
        (s['name'] ?? '').toString().toLowerCase().contains(search) || 
        (s['type'] ?? '').toString().toLowerCase().contains(search)
      ).toList();
    }

    if (activeCategoryKey != "all") {
      filtered = filtered.where((s) => 
        (s['type'] ?? '').toString().toLowerCase() == activeCategoryKey
      ).toList();
    }

    final groups = {
      "All Stores": <dynamic>[],
      "Food": <dynamic>[],
      "Grocery": <dynamic>[],
      "Medicine": <dynamic>[],
    };

    for (var store in filtered) {
      groups["All Stores"]?.add(store);
      final type = (store['type'] ?? '').toString().toLowerCase();
      if (type == "restaurant") {
        groups["Food"]?.add(store);
      } else if (type == "grocery") {
        groups["Grocery"]?.add(store);
      } else if (type == "pharmacy") {
        groups["Medicine"]?.add(store);
      }
    }

    final result = <String, List<dynamic>>{};
    if (activeCategoryKey == "all" && groups["All Stores"]!.isNotEmpty) {
      result["All Stores"] = groups["All Stores"]!;
    }
    if (groups["Food"]!.isNotEmpty) result["Restaurants"] = groups["Food"]!;
    if (groups["Grocery"]!.isNotEmpty) result["Groceries"] = groups["Grocery"]!;
    if (groups["Medicine"]!.isNotEmpty) result["Pharmacies"] = groups["Medicine"]!;

    return result;
  }

  void handleStoreClick(dynamic store) {
    if (store['_id'] == null) return;

    String routeType = "restaurant";
    final type = (store['type'] ?? '').toString().toLowerCase();
    if (["restaurant", "food", "hotel", "tiffin"].contains(type)) {
      routeType = "restaurant";
    } else if (["grocery", "groceries", "kirana"].contains(type)) {
      routeType = "grocery";
    } else if (["pharmacy", "medicine", "medical"].contains(type)) {
      routeType = "pharmacy";
    } else if (["cloth", "clothing", "fashion"].contains(type)) {
      routeType = "cloth";
    }

    Navigator.pushNamed(context, '/$routeType/${store['_id']}', arguments: {
      'restaurant': store,
      'fromSuppliers': true,
    });
  }

  @override
  Widget build(BuildContext context) {
    final categorized = getCategorizedStores();
    final savedCtx = context.watch<SavedStoresContext>();
    
    final banners = [
      {
        'id': 1,
        'title': "Order From Nearby Restaurants",
        'subtitle': "Your favorite meals, quick to your door.",
        'image': "uploads/category-restaurant.jpeg",
        'isFullImage': false
      },
      {
        'id': 2,
        'title': "",
        'subtitle': "",
        'image': "uploads/pharmacitee_offer.jpg",
        'isFullImage': true
      },
      {
        'id': 3,
        'title': "Eat Clean & Fresh",
        'subtitle': "Fresh organic groceries delivered daily.",
        'image': "uploads/category-grocery.jpeg",
        'isFullImage': false
      }
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const MobileBottomNav(activeKey: 'stores'),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.pushReplacementNamed(context, '/');
          }
        },
        child: Column(
          children: [
            MobileNavbar(
              onSearch: handleSearch,
              isScrolled: isScrolledCategories,
              showCategories: true,
              activeCategoryKey: activeCategoryKey,
              onCategorySelected: (key) => setState(() => activeCategoryKey = key),
            ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  // ── 1. Circular Categories (from Navbar) ──
                  // Already handled in Navbar

                  // ── 2. Promo Banner (AUTO SLIDER) ──
                  _buildBannerCarousel(banners),

                  // ── 3. Store Sections ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: categorized.entries.map((entry) {
                        final name = entry.key;
                        final list = entry.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.orange)),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => _scrollSection(name, true),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                                          child: const Icon(LucideIcons.chevronLeft, size: 12),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () => _scrollSection(name, false),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                                          child: const Icon(LucideIcons.chevronRight, size: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                controller: _sectionControllers[name],
                                child: Row(
                                  children: isLoading
                                    ? List.generate(3, (index) => const StoreSkeleton())
                                    : list.map((s) => StoreCard(
                                        store: s,
                                        onClick: () => handleStoreClick(s),
                                        isSaved: savedCtx.isStoreSaved(s['_id']?.toString() ?? ""),
                                        onToggleSave: (store) => savedCtx.toggleSavedStore(store),
                                      )).toList(),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }


  Widget _buildBannerCarousel(List<Map<String, dynamic>> banners) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: CarouselSlider(
            options: CarouselOptions(
              height: 200,
              viewportFraction: 1.0,
              autoPlay: true,
              autoPlayInterval: const Duration(seconds: 3),
              onPageChanged: (index, reason) => setState(() => currentSlide = index),
            ),
            items: banners.map((banner) {
              final isFull = banner['isFullImage'] == true;
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 4)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImageUtils.buildImage(banner['image'] as String, fit: isFull ? BoxFit.contain : BoxFit.fill),
                    if (!isFull) ...[
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(banner['title'] as String, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(banner['subtitle'] as String, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        // Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: banners.asMap().entries.map((entry) {
            return Container(
              width: currentSlide == entry.key ? 12 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: currentSlide == entry.key ? Colors.orange : Colors.grey.shade300,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}


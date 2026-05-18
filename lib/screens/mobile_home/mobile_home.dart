import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../context/wishlist_context.dart';
import '../../hooks/use_all_businesses.dart';
import '../../widgets/mobile_navbar.dart';
import '../../widgets/mobile_bottom_nav.dart';
import 'grocery_showcase_mobile.dart';
import 'food_showcase_mobile.dart';
import 'medicine_showcase_mobile.dart';
import 'mobile_featured_products_section.dart';
import 'mobile_hot_selling_section.dart';
import 'new_arrivals_section_mobile.dart';
import 'all_stores_section_mobile.dart';
import '../../widgets/mobile_home/mobile_flash_sales_section.dart';
import '../../widgets/mobile_home/mobile_home_components.dart';

// Removed duplicate components moved to mobile_home_components.dart

// ── MAIN COMPONENT ──────────────────────────────────────────────────────────
class MobileHome extends StatefulWidget {
  const MobileHome({super.key});

  @override
  State<MobileHome> createState() => _MobileHomeState();
}

class _MobileHomeState extends State<MobileHome> {
  final ScrollController _scrollController = ScrollController();
  bool isScrolled = false;
  bool showLocationModal = false;
  bool isLocationLoading = false;

  final Map<String, ScrollController> _horizontalControllers = {};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.offset > 50 && !isScrolled) {
        setState(() => isScrolled = true);
      } else if (_scrollController.offset <= 50 && isScrolled) {
        setState(() => isScrolled = false);
      }
    });
    _checkLocation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AllBusinessesProvider>().fetchBusinesses();
        context.read<WishlistContext>().fetchWishlist();
      }
    });
  }

  Future<void> _checkLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString("userLocation");
    final dismissed = prefs.getString("locationModalDismissed");
    if (saved == null && dismissed == null) {
      Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => showLocationModal = true);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    for (var controller in _horizontalControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _handleHorizontalScroll(String key, bool right) {
    final controller = _horizontalControllers.putIfAbsent(key, () => ScrollController());
    if (controller.hasClients) {
      final amount = right ? 250.0 : -250.0;
      controller.animateTo(
        (controller.offset + amount).clamp(0.0, controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allBizProv = Provider.of<AllBusinessesProvider>(context);
    final List<dynamic> allBusinesses = allBizProv.data;

    final bool isLoadingBusinesses = allBizProv.isLoading;

    // Derived logic
    final Map<String, List<dynamic>> businessGroups = {};
    for (var b in allBusinesses) {
      final type = normalizeBusinessType(b['type']);
      if (type.isNotEmpty) {
        businessGroups[type] = businessGroups[type] ?? [];
        businessGroups[type]!.add(b);
      }
    }

    final List<String> availableTypes = ["grocery", "pharmacy", "restaurant", "cloth"]
        .where((t) => (businessGroups[t]?.length ?? 0) > 0)
        .toList();

    final List<Map<String, dynamic>> heroBanners = [
      {
        "id": "hero-food",
        "image": "uploads/category-restaurant.jpeg",
        "title": "Find the restaurants",
        "path": "/suppliers?type=restaurant",
      },
      {
        "id": "hero-grocery",
        "image": "uploads/category-grocery.jpeg",
        "title": "Wholesale Grocery Stores",
        "path": "/suppliers?type=grocery",
      },
      {
        "id": "hero-pharmacy",
        "image": "uploads/category-pharmacy.jpg",
        "title": "Trusted Pharmacies",
        "path": "/suppliers?type=pharmacy",
      },
    ];

    final List<String> orderedTypes = availableTypes
        .where((t) => !["grocery", "pharmacy", "restaurant"].contains(t))
        .toList();

    // Fake coupon data (normally from Redux/Provider)
    final Map<String, List<Map<String, dynamic>>> typeOfferCards = {
      'grocery': [], 'pharmacy': [], 'restaurant': []
    };

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Content
          Positioned.fill(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  // Spacer for Navbar (height 140 base + optional categories)
                  const SizedBox(height: 300),

                  if (isLoadingBusinesses && allBusinesses.isEmpty)
                    const SizedBox(
                      height: 400,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.orange),
                      ),
                    )
                  else if (allBusinesses.isEmpty)
                    SizedBox(
                      height: 400,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.storefront_outlined, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text("No stores found nearby", style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () => allBizProv.fetchBusinesses(),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                              child: const Text("Retry"),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Hero Carousel
                          MobileHeroCarousel(
                            banners: heroBanners,
                            onBannerClick: (banner) => Navigator.pushNamed(context, banner['path']),
                          ),
                          const SizedBox(height: 24),

                          // Main Sections
                          const MobileHotSellingSection(),
                          const SizedBox(height: 24),
                          const MobileFlashSalesSection(),
                          const SizedBox(height: 24),
                          const NewArrivalsSectionMobile(),
                          const SizedBox(height: 24),

                          // Grocery Showcase
                          const GroceryShowcaseMobile(businessType: "grocery"),
                          if (typeOfferCards['grocery']!.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            const SectionHeader(title: "Grocery Deals"),
                            _buildHorizontalList('grocery-deals', typeOfferCards['grocery']!.map((c) => CouponCard(coupon: c, onClick: () {})).toList()),
                          ],

                          const SizedBox(height: 24),
                          const MedicineShowcaseMobile(),
                          if (typeOfferCards['pharmacy']!.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            const SectionHeader(title: "Medicine Deals"),
                            _buildHorizontalList('medicine-deals', typeOfferCards['pharmacy']!.map((c) => CouponCard(coupon: c, onClick: () {})).toList()),
                          ],

                          const SizedBox(height: 24),
                          const FoodShowcaseMobile(),
                          if (typeOfferCards['restaurant']!.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            const SectionHeader(title: "Food Deals"),
                            _buildHorizontalList('food-deals', typeOfferCards['restaurant']!.map((c) => CouponCard(coupon: c, onClick: () {})).toList()),
                          ],

                          // Other Categories
                          ...orderedTypes.map((type) {
                            final meta = typeMeta[type]!;
                            final stores = businessGroups[type] ?? [];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Container(width: 4, height: 16, decoration: BoxDecoration(color: meta['dot'], borderRadius: BorderRadius.circular(4))),
                                    const SizedBox(width: 8),
                                    Text(meta['label'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SectionHeader(title: "${meta['label']} Stores Near You"),
                                _buildHorizontalList('stores-$type', stores.map((s) => StoreCard(store: s, onClick: (biz) => Navigator.pushNamed(context, '/restaurant/${biz['_id']}'))).toList()),
                              ],
                            );
                          }),

                          const SizedBox(height: 24),
                          const MobileFeaturedProductsSection(),
                          const SizedBox(height: 32),
                          const AllStoresSectionMobile(),
                          const SizedBox(height: 100), // Bottom padding
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Sticky Header (Navbar + Categories)
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(
              color: Colors.white,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MobileNavbar(
                    isScrolled: isScrolled,
                    showCategories: true,
                    onSearch: (txt) => Navigator.pushNamed(context, '/products/category', arguments: {'search': txt}),
                  ),
                ],
              ),
            ),
          ),
          
        ],
      ),
      bottomNavigationBar: const MobileBottomNav(activeKey: 'home'),
    );
  }

  Widget _buildHorizontalList(String key, List<Widget> children) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SingleChildScrollView(
          controller: _horizontalControllers.putIfAbsent(key, () => ScrollController()),
          scrollDirection: Axis.horizontal,
          child: Row(children: children),
        ),
        Positioned(
          left: 0,
          child: IconButton(
            onPressed: () => _handleHorizontalScroll(key, false),
            icon: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.chevron_left)),
          ),
        ),
        Positioned(
          right: 0,
          child: IconButton(
            onPressed: () => _handleHorizontalScroll(key, true),
            icon: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.chevron_right)),
          ),
        ),
      ],
    );
  }
}

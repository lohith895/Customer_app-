import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;


import '../widgets/floating_product_action_bar.dart';
import '../widgets/modern_product_card.dart';
import '../widgets/modals/order_via_chat_modal.dart';

import '../context/cart_context.dart';
import '../context/wishlist_context.dart';
import '../api/api.dart';
import '../utils/image_utils.dart';
import '../utils/nav_utils.dart';
import '../context/location_context.dart';
import '../utils/app_assets.dart';
import '../widgets/mobile_navbar.dart';

class MobileStoreSpecificPage extends StatefulWidget {
  final String? storeId;
  final String? businessType;
  final Map<String, dynamic>? initialData;

  const MobileStoreSpecificPage({
    super.key,
    this.storeId,
    this.businessType,
    this.initialData,
  });

  @override
  State<MobileStoreSpecificPage> createState() => _MobileStoreSpecificPageState();
}

class _MobileStoreSpecificPageState extends State<MobileStoreSpecificPage> {
  bool isLoading = true;
  dynamic restaurant;
  List<dynamic> categories = [];
  List<dynamic> products = [];
  String orderType = "delivery";
  String searchQuery = "";
  String viewMode = "image"; // "image" (grid) or "list"
  bool showScrollHeader = false;
  final ScrollController _scrollController = ScrollController();
  final ScrollController _categoryRailController = ScrollController();
  io.Socket? socket;
  
  // Custom Request states
  bool showMedReqModal = false;
  String requestNotes = "";
  List<dynamic> uploadFiles = [];
  
  // Conflict states
  bool showConflictModal = false;
  dynamic pendingItem;

  String foodTypeFilter = "All"; // "All", "Veg", "Non-Veg", "Bestsellers"
  String activeCategory = "All";
  String sortBy = "Relevance";
  Map<String, bool> updatingQuantity = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      restaurant = widget.initialData;
      isLoading = false; // Render immediately
    }
    _fetchData();
    _scrollController.addListener(_onScroll);
    _initSocket();
  }

  void _initSocket() {
    try {
      socket = io.io(Api.baseUrl, <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': true,
      });

      socket?.onConnect((_) => debugPrint('Store Socket connected'));
      socket?.onDisconnect((_) => debugPrint('Store Socket disconnected'));

      socket?.on('menuUpdated', (data) {
        final bId = data is Map ? data['businessId']?.toString() : null;
        if (bId == widget.storeId) {
          debugPrint('Real-time menu update received');
          Fluttertoast.showToast(msg: "Store menu updated", gravity: ToastGravity.BOTTOM);
          _fetchMenu();
        }
      });

      socket?.on('bulkMenuUpdate', (data) {
        final bId = data is Map ? data['businessId']?.toString() : null;
        if (bId == widget.storeId) {
          debugPrint('Real-time bulk menu update received');
          Fluttertoast.showToast(msg: "Store menu updated", gravity: ToastGravity.BOTTOM);
          _fetchMenu();
        }
      });
    } catch (e) {
      debugPrint('Socket init error: $e');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _categoryRailController.dispose();
    socket?.disconnect();
    socket?.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.offset > 300 && !showScrollHeader) {
      setState(() => showScrollHeader = true);
    } else if (_scrollController.offset <= 300 && showScrollHeader) {
      setState(() => showScrollHeader = false);
    }
  }

  Future<void> _fetchData() async {
    setState(() => isLoading = true);
    try {
      final storeId = widget.storeId ?? "";
      final res = await Api.get('/api/restaurants/public/$storeId');
      if (mounted && res != null && res['success'] == true) {
        setState(() {
          restaurant = res['data'];
        });
        await _fetchMenu();
      } else if (widget.initialData == null) {
        // Only show error if we didn't have initial data to fallback on
        Fluttertoast.showToast(msg: "Store not found");
      } else {
        // If API fails but we have initial data, just fetch menu
        await _fetchMenu();
      }
    } catch (e) {
      debugPrint("Error fetching store data: $e");
      if (widget.initialData == null) {
        Fluttertoast.showToast(msg: "Error loading store details");
      } else {
        await _fetchMenu(); // Try fetching menu anyway
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchMenu() async {
    // Simulated menu fetch
    try {
      final storeId = widget.storeId ?? "";
      final type = widget.businessType ?? restaurant?['businessType'] ?? restaurant?['type'] ?? 'grocery';
      final res = await Api.get('/api/menu/public/by-business-type?businessId=$storeId&type=$type&page=1&limit=200');
      if (mounted && res != null) {
        setState(() {
          final data = res['data'];
          if (data is Map) {
            final List rawItems = data['items'] ?? [];
            products = rawItems.where((i) => i != null).toList();
            categories = data['categories'] ?? [];
          } else if (data is List) {
            products = data;
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching menu: $e");
      Fluttertoast.showToast(msg: "Error updating menu items");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final type = widget.businessType ?? restaurant?['businessType'] ?? restaurant?['type'] ?? 'grocery';
    final themeColor = _getThemeColor(type);

    final cartCtx = context.watch<CartContext>();
    final carts = cartCtx.carts;
    final cart = carts.isNotEmpty && carts[0]['restaurantId']?.toString() == restaurant?['_id']?.toString() ? carts[0] : null;

    if (restaurant == null && !isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text("Store Not Found")),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.store_outlined, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text("We couldn't find this store.", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text("Go Back")),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverToBoxAdapter(child: SafeArea(bottom: false, child: _buildTopAppBar())),
                    SliverToBoxAdapter(child: _buildSecondaryHeader()),
                    _buildBannerAndLogo(),
                    _buildStoreDetails(),
                    SliverToBoxAdapter(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCategorySidebar(),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ..._buildProductsListWidgets(themeColor),
                                _buildCustomRequestGuide(),
                                const SizedBox(height: 100),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (showScrollHeader) _buildStickyHeader(),
                
                // Floating Action Bar
                Positioned(
                  bottom: (cart != null && cart['items'].isNotEmpty) 
                    ? (restaurant?['businessType'] == 'pharmacy' ? 170 : 110) 
                    : (restaurant?['businessType'] == 'pharmacy' ? 95 : 25),
                  left: 20,
                  right: 20,
                  child: FloatingProductActionBar(
                    showTooltipInitially: true,
                    viewMode: viewMode,
                    onViewModeChanged: (v) => setState(() => viewMode = v),
                    onSortTap: () => _showSortMenu(),
                    onFilterTap: () => _showFilterDrawer(),
                    onOrderChatTap: () {
                      showDialog(
                        context: context,
                        barrierDismissible: true,
                        builder: (context) => OrderViaChatModal(
                          restaurantId: restaurant?['_id']?.toString() ?? "",
                          restaurantName: restaurant?['name'] ?? "Store",
                          ownerId: restaurant?['owner']?.toString() ?? restaurant?['userId']?.toString(),
                        ),
                      );
                    },
                  ),
                ),
      
                _buildBottomActionBar(cart),
                if (showMedReqModal) Positioned.fill(child: _buildMedicineRequestModal()),
                if (showConflictModal) Positioned.fill(child: _buildConflictModal()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySidebar() {
    return Container(
      width: 90,
      color: const Color(0xFFF1F5F9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          ...List.generate(categories.length + 1, (index) {
            if (index == 0) {
              return _buildSidebarItem(
                label: "Menu",
                initial: "Menu",
                isActive: activeCategory == "All",
                onTap: () {
                  setState(() => activeCategory = "All");
                  _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                },
                color: Colors.orange,
              );
            }
            
            final cat = categories[index - 1];
            final name = cat['category'] ?? "Category";
            final isActive = activeCategory == name;
            final initial = name.isNotEmpty ? name[0].toUpperCase() : "?";
            
            final railColors = [Colors.blue, Colors.pink, Colors.green, Colors.purple, Colors.orange, Colors.red, Colors.teal];
            final itemColor = railColors[index % railColors.length];
            
            return _buildSidebarItem(
              label: name,
              initial: initial,
              isActive: isActive,
              onTap: () => setState(() => activeCategory = name),
              color: itemColor,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required String label, 
    required String initial, 
    required bool isActive, 
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: isActive ? color : color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                boxShadow: isActive ? [BoxShadow(color: color.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))] : null,
              ),
              child: Center(
                child: initial == "Menu" 
                  ? const Text("Menu", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))
                  : Text(
                      initial, 
                      style: TextStyle(
                        color: isActive ? Colors.white : color, 
                        fontWeight: FontWeight.bold, 
                        fontSize: 20
                      )
                    ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getThemeColor(String type) {
    switch (type.toLowerCase()) {
      case 'restaurant': return Colors.orange;
      case 'pharmacy': return Colors.blue;
      case 'grocery': return Colors.green;
      case 'cloth': return Colors.pink;
      default: return Colors.orange;
    }
  }

  Widget _buildTopAppBar() {
    final locationCtx = context.watch<LocationContext>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
      child: Row(
        children: [
          // Logo
          ImageUtils.buildImage(AppAssets.logo, height: 24),
          const SizedBox(width: 8),
          // Location
          Expanded(
            child: GestureDetector(
              onTap: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => MobileLocationModal(),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, size: 12, color: Colors.orange),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(
                        locationCtx.displayLocation,
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, size: 12, color: Color(0xFF94A3B8)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Lang EN
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text("EN", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 4),
          // Icons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite_border, size: 18, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Icon(Icons.shopping_cart_outlined, size: 18, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Icon(Icons.notifications_none, size: 18, color: Colors.grey.shade600),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      color: Colors.white,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade100),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)],
              ),
              child: const Icon(Icons.chevron_left, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 20, color: Colors.grey.shade400),
                  const SizedBox(width: 8),
                  Text("Search products...", style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerAndLogo() {
    final cover = ImageUtils.extractImageUrl(restaurant) ?? "";
    final logo = ImageUtils.extractImageUrl(restaurant) ?? restaurant?['logo'] ?? "";

    return SliverToBoxAdapter(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Banner
          ImageUtils.buildImage(
            cover,
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          // Overlapping Circular Logo
          Positioned(
            bottom: -35,
            left: 16,
            child: Container(
              width: 75,
              height: 75,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: ClipOval(
                child: ImageUtils.buildImage(logo, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreDetails() {
    final name = restaurant?['name'] ?? "Store";
    final addr = restaurant?['address']?['formatted'] ?? "No address";
    final status = restaurant?['online'] == true ? "Open Now" : "Closed";
    final open = restaurant?['operatingHours']?['openTime'];
    final close = restaurant?['operatingHours']?['closeTime'];
    final hours = (open != null && close != null) ? "$open - $close" : "07:00 - 22:30";

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 45, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)))),
                _buildOrderTypeSwitcher(),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF94A3B8)),
                const SizedBox(width: 4),
                Expanded(child: Text(addr, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: restaurant?['online'] == true ? Colors.green : Colors.red),
                const SizedBox(width: 4),
                Text(status, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: restaurant?['online'] == true ? Colors.green : Colors.red)),
                const SizedBox(width: 4),
                Expanded(child: Text("· $hours", style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 20),
            _buildFilterTabs(),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    final type = widget.businessType ?? restaurant?['businessType'] ?? restaurant?['type'] ?? 'grocery';
    final isRestaurant = type.toLowerCase() == 'restaurant';

    if (isRestaurant) {
      final tabs = [
        {'id': 'All', 'label': 'All', 'icon': LucideIcons.layers},
        {'id': 'Veg', 'label': 'Veg', 'icon': Icons.circle, 'color': Colors.green},
        {'id': 'Non-Veg', 'label': 'Non-Veg', 'icon': Icons.circle, 'color': Colors.red},
        {'id': 'Bestsellers', 'label': 'Bestsellers', 'icon': LucideIcons.star, 'color': Colors.orange},
      ];

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.map((t) {
            final active = foodTypeFilter == t['id'];
            return GestureDetector(
              onTap: () => setState(() => foodTypeFilter = t['id'] as String),
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: active ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                ),
                child: Row(
                  children: [
                    if (t['icon'] != null) ...[
                      Icon(t['icon'] as IconData, size: 14, color: active ? Colors.white : (t['color'] as Color? ?? const Color(0xFF64748B))),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      t['label'] as String,
                      style: TextStyle(color: active ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );
    } else {
      // Store specific categories
      List<Map<String, dynamic>> dynamicTabs = [
        {'id': 'All', 'label': 'All', 'icon': LucideIcons.layers},
      ];

      for (var cat in categories) {
        final catName = cat['category'] ?? "Uncategorized";
        dynamicTabs.add({
          'id': catName,
          'label': catName,
          'icon': LucideIcons.tag,
        });
      }

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: dynamicTabs.map((t) {
            final active = activeCategory == t['id'];
            return GestureDetector(
              onTap: () => setState(() => activeCategory = t['id'] as String),
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: active ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                ),
                child: Row(
                  children: [
                    Icon(t['icon'] as IconData, size: 14, color: active ? Colors.white : const Color(0xFF64748B)),
                    const SizedBox(width: 8),
                    Text(
                      t['label'] as String,
                      style: TextStyle(color: active ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );
    }
  }

  void _showSortMenu() {
    final RenderBox? button = context.findRenderObject() as RenderBox?;
    if (button == null) return;
    
    final RenderBox? overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: context,
      position: position,
      items: [
        const PopupMenuItem(value: "Relevance", child: Text("Relevance")),
        const PopupMenuItem(value: "Price: Low to High", child: Text("Price: Low to High")),
        const PopupMenuItem(value: "Price: High to Low", child: Text("Price: High to Low")),
      ],
    ).then((v) {
      if (v != null) {
        setState(() {
          sortBy = v;
          if (v == "Price: Low to High") {
            products.sort((a, b) => (a['salePrice'] ?? a['price'] ?? 0).compareTo(b['salePrice'] ?? b['price'] ?? 0));
          } else if (v == "Price: High to Low") {
            products.sort((a, b) => (b['salePrice'] ?? b['price'] ?? 0).compareTo(a['salePrice'] ?? a['price'] ?? 0));
          }
        });
      }
    });
  }

  void _showFilterDrawer() {
    Fluttertoast.showToast(msg: "Filter options coming soon!");
  }



  Widget _buildOrderTypeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildOrderTypeBtn("delivery", "Delivery"),
          _buildOrderTypeBtn("pickup", "Pick-up"),
        ],
      ),
    );
  }

  Widget _buildOrderTypeBtn(String type, String label) {
    final active = orderType == type;
    return GestureDetector(
      onTap: () => setState(() => orderType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          boxShadow: active ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))] : null,
        ),
        child: Text(
          label, 
          style: TextStyle(
            fontSize: 11, 
            fontWeight: active ? FontWeight.bold : FontWeight.w600, 
            color: active ? const Color(0xFF0F172A) : const Color(0xFF64748B)
          )
        ),
      ),
    );
  }

  List<Widget> _buildProductsListWidgets(Color themeColor) {
    if (activeCategory == "All") {
      List<Widget> widgets = [];
      
      if (categories.isEmpty && products.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: products.map((p) => SizedBox(
                width: (MediaQuery.of(context).size.width - 48) / 2,
                child: _buildProductGridItem(p, themeColor),
              )).toList(),
            ),
          )
        );
      } else {
        for (var cat in categories) {
          final catName = cat['category'] ?? "Uncategorized";
          final filtered = products.where((p) {
            final pCat = p['category'] ?? "Uncategorized";
            bool catMatches = pCat.toString().toLowerCase() == catName.toString().toLowerCase();
            bool foodTypeMatches = _checkFoodType(p);
            return catMatches && foodTypeMatches;
          }).toList();
          
          if (filtered.isNotEmpty) {
            widgets.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    catName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                  ),
                ),
              )
            );
            
            widgets.add(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: filtered.map((p) => SizedBox(
                    width: (MediaQuery.of(context).size.width - 48) / 2,
                    child: _buildProductGridItem(p, themeColor),
                  )).toList(),
                ),
              )
            );
          }
        }
      }
      return widgets;
    }

    final filtered = products.where((p) {
      final nameMatches = (p['name'] ?? "").toString().toLowerCase().contains(searchQuery.toLowerCase());
      final pCat = p['category'] ?? "Uncategorized";
      bool catMatches = activeCategory == "All" || pCat.toString().toLowerCase() == activeCategory.toLowerCase();
      bool foodTypeMatches = _checkFoodType(p);
      return nameMatches && catMatches && foodTypeMatches;
    }).toList();

    if (filtered.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: Text("No products found", style: TextStyle(color: Colors.grey))),
        )
      ];
    }

    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Wrap(
          spacing: 16,
          runSpacing: 16,
          children: filtered.map((p) => SizedBox(
            width: (MediaQuery.of(context).size.width - 48) / 2,
            child: _buildProductGridItem(p, themeColor),
          )).toList(),
        ),
      )
    ];
  }

  bool _checkFoodType(dynamic p) {
    if (foodTypeFilter == "All") return true;
    final foodTypeRaw = p['foodType'] ?? p['details']?['restaurant']?['foodType'];
    final String foodType = (foodTypeRaw ?? "veg").toString().toLowerCase();
    final bool isVeg = foodType.contains("veg") && !foodType.contains("non");
    if (foodTypeFilter == "Veg") return isVeg;
    if (foodTypeFilter == "Non-Veg") return !isVeg;
    return true;
  }

  Widget _buildProductGridItem(dynamic item, Color themeColor) {
    final type = widget.businessType ?? restaurant?['businessType'] ?? restaurant?['type'] ?? 'grocery';
    final cartCtx = context.watch<CartContext>();
    final wishlistCtx = context.watch<WishlistContext>();
    final id = item['_id']?.toString() ?? "";
    
    return ModernProductCard(
      item: item,
      businessType: type,
      isInWishlist: wishlistCtx.isInWishlist(id),
      quantity: cartCtx.getItemQuantity(id),
      onTap: () => NavUtils.pushNamedDebounced(context, '/product/$id', arguments: {'product': item, 'restaurant': restaurant}),
      onToggleWishlist: () async {
        final res = await wishlistCtx.toggleWishlist(id);
        if (res['success']) {
          Fluttertoast.showToast(msg: res['message']);
        }
      },
      onAdd: () => _handleAddToCart(item),
      onIncrement: () async {
        setState(() => updatingQuantity[id] = true);
        try {
          await cartCtx.incrementItem(id);
        } finally {
          if (mounted) setState(() => updatingQuantity[id] = false);
        }
      },
      onDecrement: () async {
        setState(() => updatingQuantity[id] = true);
        try {
          await cartCtx.decrementItem(id);
        } finally {
          if (mounted) setState(() => updatingQuantity[id] = false);
        }
      },
    );
  }

  void _handleAddToCart(dynamic item) async {
    final cartCtx = context.read<CartContext>();
    final type = widget.businessType ?? restaurant?['businessType'] ?? restaurant?['type'] ?? 'grocery';
    final price = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0).toString()) ?? 0.0;
    final itemId = (item['_id'] ?? item['id'] ?? "").toString();

    await cartCtx.addToCart(
      restaurantId: restaurant?['_id']?.toString() ?? "",
      restaurantName: restaurant?['name'] ?? "Store",
      items: [{
        'itemId': itemId,
        'name': item['name'] ?? item['productName'] ?? item['title'] ?? "Product",
        'quantity': 1,
        'unitPrice': price,
        'totalPrice': price,
        'photos': item['photos'] ?? (item['image'] != null ? [item['image']] : []),
      }],
      serviceType: restaurant?['serviceType'] ?? "delivery",
      paymentModes: (restaurant?['paymentModesAccepted'] as List?)?.cast<String>() ?? [],
      businessType: type,
      pincode: restaurant?['address']?['pinCode']?.toString() ?? "",
      country: restaurant?['address']?['country']?.toString() ?? "India",
      itemDetails: item,
    );
    Fluttertoast.showToast(msg: "Added to cart!");
  }


  Widget _buildStickyHeader() {
    final name = restaurant?['name'] ?? "Store";
    final addr = restaurant?['address']?['formatted'] ?? "";
    final status = restaurant?['online'] == true ? "Open Now" : "Closed";
    final open = restaurant?['operatingHours']?['openTime'];
    final close = restaurant?['operatingHours']?['closeTime'];
    final hours = (open != null && close != null) ? "$open - $close" : "07:00 - 22:30";

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Icon(Icons.chevron_left, size: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)))),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 42),
                child: Text(addr, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(left: 42),
                child: Row(
                  children: [
                    Icon(Icons.access_time, size: 10, color: restaurant?['online'] == true ? Colors.green : Colors.red),
                    const SizedBox(width: 4),
                    Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: restaurant?['online'] == true ? Colors.green : Colors.red)),
                    const SizedBox(width: 8),
                    Text("· $hours", style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionBar(dynamic cart) {
    final cartCtx = context.watch<CartContext>();
    
    return Positioned(
      bottom: 20,
      left: 16,
      right: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (restaurant?['businessType'] == 'pharmacy')
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                onPressed: () => setState(() => showMedReqModal = true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 5,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.upload_file, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text("Medicine Request / Upload", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          if (cart != null && cart['items'].isNotEmpty)
            GestureDetector(
              onTap: () => NavUtils.pushNamedDebounced(context, '/checkout'),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.orange.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        "${cart['items'].length} Item | ₹${cartCtx.totalAmount}", 
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text("VIEW CART", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        SizedBox(width: 4),
                        Icon(Icons.shopping_bag, color: Colors.white, size: 16),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMedicineRequestModal() {
    return Container(
      color: Colors.black54,
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Medicine Request", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => showMedReqModal = false)),
              ],
            ),
            const SizedBox(height: 16),
            const Text("Upload prescription or describe your requirements", style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
              child: TextField(
                maxLines: 4,
                onChanged: (v) => requestNotes = v,
                decoration: const InputDecoration(hintText: "E.g. Paracetamol 500mg - 1 strip", border: InputBorder.none, hintStyle: TextStyle(fontSize: 13)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _buildUploadBox(Icons.camera_alt, "Camera"),
                const SizedBox(width: 12),
                _buildUploadBox(Icons.image, "Gallery"),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Fluttertoast.showToast(msg: "Request submitted successfully");
                  setState(() => showMedReqModal = false);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text("Submit Request", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadBox(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Icon(icon, color: Colors.blue),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildConflictModal() {
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 48),
            const SizedBox(height: 16),
            const Text("Replace cart items?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text("Your cart contains items from another store. Clear cart and add this item?", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(onPressed: () => setState(() => showConflictModal = false), child: const Text("CANCEL")),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      context.read<CartContext>().clearCart();
                      setState(() => showConflictModal = false);
                      Fluttertoast.showToast(msg: "Cart cleared. You can now add items from this store.");
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                    child: const Text("CLEAR CART", style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomRequestGuide() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Want something custom?",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
          ),
          const SizedBox(height: 4),
          RichText(
            text: const TextSpan(
              style: TextStyle(fontSize: 13, color: Color(0xFF166534)),
              children: [
                TextSpan(text: "Use the sticky "),
                TextSpan(text: "Order Chat", style: TextStyle(fontWeight: FontWeight.bold)),
                TextSpan(text: " button near filters for quick requests."),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => OrderViaChatModal(
                  restaurantId: restaurant?['_id']?.toString() ?? "",
                  restaurantName: restaurant?['name'] ?? "Store",
                  ownerId: restaurant?['owner']?.toString() ?? restaurant?['userId']?.toString(),
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFDCFCE7)),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text("Show Guide", style: TextStyle(color: Color(0xFF166534), fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

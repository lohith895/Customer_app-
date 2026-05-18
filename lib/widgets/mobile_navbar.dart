import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:shared_preferences/shared_preferences.dart';

// Assuming you have these context files based on your structure
import '../context/cart_context.dart';
import '../context/location_context.dart';
import '../context/wishlist_context.dart';
import '../context/auth_context.dart';
import '../api/api.dart';
import '../utils/image_utils.dart';
import '../utils/app_assets.dart';
import 'category_circles_row.dart';

// Using a custom highlight match for text
class HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle style;
  final TextStyle highlightStyle;

  const HighlightedText({
    super.key,
    required this.text,
    required this.query,
    required this.style,
    required this.highlightStyle,
  });

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, style: style);
    
    final matches = query.toLowerCase().allMatches(text.toLowerCase());
    if (matches.isEmpty) return Text(text, style: style);
    
    List<TextSpan> spans = [];
    int start = 0;
    for (var match in matches) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start), style: style));
      }
      spans.add(TextSpan(text: text.substring(match.start, match.end), style: highlightStyle));
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: style));
    }
    
    return RichText(
      text: TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class MobileBackButton extends StatelessWidget {
  final VoidCallback? onClick;
  final double size;

  const MobileBackButton({super.key, this.onClick, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (onClick != null) {
          onClick!();
        } else {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.of(context).pushReplacementNamed('/');
          }
        }
      },
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(Icons.chevron_left, size: size, color: Colors.grey.shade700),
      ),
    );
  }
}

class Badge extends StatelessWidget {
  final int count;
  final Color bgColor;
  final Color textColor;
  final Widget child;

  const Badge({
    super.key,
    required this.count,
    required this.child,
    this.bgColor = Colors.orange,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (count > 0)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Center(
                child: Text(
                  count > 99 ? '99+' : count.toString(),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class MobileNavbar extends StatefulWidget {
  final Function(String)? onSearch;
  final bool hideTabsRow;
  final bool useStoreSearchStyle;
  final Widget? filterSlot;
  final bool hideSearchBar;
  final bool showCategories;
  final bool isScrolled;
  final Function(String)? onCategorySelected;
  final String activeCategoryKey;

  const MobileNavbar({
    super.key,
    this.onSearch,
    this.hideTabsRow = false,
    this.useStoreSearchStyle = false,
    this.filterSlot,
    this.hideSearchBar = false,
    this.showCategories = false,
    this.isScrolled = false,
    this.onCategorySelected,
    this.activeCategoryKey = "all",
  });

  @override
  State<MobileNavbar> createState() => _MobileNavbarState();
}

class _MobileNavbarState extends State<MobileNavbar> {
  String activeLanguage = "en";
  int _myRequestsUnreadCount = 0;
  List<dynamic> notifications = [];
  bool showNotifications = false;
  io.Socket? socket;

  @override
  void initState() {
    super.initState();
    _loadLang();
    _loadSavedLocation();
    _connectSocket();
    _fetchUnreadRequests();
    Timer.periodic(const Duration(seconds: 30), (timer) {
      _fetchUnreadRequests();
    });
  }

  @override
  void dispose() {
    socket?.disconnect();
    super.dispose();
  }

  Future<void> _loadLang() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      activeLanguage = prefs.getString("lang") ?? "en";
    });
  }

  Future<void> _loadSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString("userLocation");
    if (saved != null) {
      try {
        final data = jsonDecode(saved);
        if (data['location'] != null) {
          if (mounted) {
            // context.read<LocationContext>().setLocation(data['location']);
          }
        }
      } catch (e) {
        // Ignore
      }
    }
  }

  void _connectSocket() {
    // Assuming backend url is Api.baseUrl
    socket = io.io(Api.baseUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });
    
    socket?.connect();
    
    socket?.on("orderStatusUpdate", (data) {
      if (mounted && data != null) {
        final isCancelled = data['status'].toString().toLowerCase().contains('cancel');
        final idStr = data['_id'].toString();
        setState(() {
          notifications.insert(0, {
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'text': isCancelled 
               ? 'Order #${idStr.substring(idStr.length > 6 ? idStr.length - 6 : 0)} cancelled by restaurant'
               : 'Order #${idStr.substring(idStr.length > 6 ? idStr.length - 6 : 0)} → ${data['status'].toString().replaceAll('_', ' ')}',
            'time': TimeOfDay.now().format(context),
            'read': false,
            'orderId': data['_id'],
            'isCancelled': isCancelled,
          });
        });
      }
    });

    socket?.on("orderAccepted", (data) {
      if (mounted && data != null) {
        setState(() {
          notifications.insert(0, {
             'id': DateTime.now().millisecondsSinceEpoch.toString(),
             'text': data['message'],
             'time': TimeOfDay.now().format(context),
             'read': false,
             'orderId': data['orderId'],
             'isCancelled': false,
          });
        });
      }
    });
  }

  Future<void> _fetchUnreadRequests() async {
    try {
      final authCtx = context.read<AuthContext>();
      if (authCtx.isAuthenticated) {
        final res = await Api.get('/api/customer-requests/unread-count');
        if (mounted && res != null && res['success'] == true) {
          setState(() {
            _myRequestsUnreadCount = res['data']['unreadCount'];
          });
        }
      }
    } catch (e) {
      // Ignore
    }
  }

  void handleLanguageChange(String lang) async {
    setState(() {
      activeLanguage = lang;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("lang", lang);
    // Broadcast language change if needed
  }

  void openSearchModal() {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => MobileSearchModal(
        onSearch: widget.onSearch,
      ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    ));
  }

  void openLocationModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const MobileLocationModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationCtx = context.watch<LocationContext>();
    final cartCtx = context.watch<CartContext>();
    final wishlistCtx = context.watch<WishlistContext>();
    final authCtx = context.watch<AuthContext>();

    int cartCount = cartCtx.totalItems;
    int wishlistCount = wishlistCtx.items.length;
    String displayLocation = locationCtx.displayLocation;
    final currentRoute = ModalRoute.of(context)?.settings.name;
    bool isSellersActive = currentRoute == '/suppliers' || currentRoute == '/stores';
    bool isProductsActive = !isSellersActive;
    
    int unreadCount = notifications.where((n) => n['read'] == false).length + _myRequestsUnreadCount;
    bool hasUser = authCtx.isAuthenticated;
    final isScrolled = widget.isScrolled;
    // Final cleanup of unused variables

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000), // 0.05 alpha black
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: isScrolled ? 0 : null,
              curve: Curves.easeInOut,
              decoration: const BoxDecoration(),
              clipBehavior: Clip.hardEdge,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    // Logo
                    GestureDetector(
                      onTap: () => Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false),
                      child: ImageUtils.buildImage(
                        AppAssets.logo,
                        height: 32,
                        errorWidget: const Text('Ai', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w900, fontSize: 24)),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Location Selector
                    Expanded(
                      child: GestureDetector(
                        onTap: openLocationModal,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 16, color: Colors.orange),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  displayLocation,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF94A3B8)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Language Switch
                    Container(
                      height: 28,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => handleLanguageChange("en"),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: activeLanguage == "en" ? Colors.orange : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  "EN",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: activeLanguage == "en" ? Colors.white : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => handleLanguageChange("te"),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: activeLanguage == "te" ? Colors.orange : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  "తె",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: activeLanguage == "te" ? Colors.white : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Action Icons
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/wishlist'),
                      child: Badge(
                        count: wishlistCount,
                        bgColor: Colors.pink,
                        child: const Icon(Icons.favorite_border, size: 22, color: Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/checkout'),
                      child: Badge(
                        count: cartCount,
                        child: const Icon(Icons.shopping_cart_outlined, size: 22, color: Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => setState(() => showNotifications = !showNotifications),
                      child: Badge(
                        count: unreadCount,
                        bgColor: Colors.red,
                        child: const Icon(Icons.notifications_none, size: 22, color: Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        if (hasUser) {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text("Logout"),
                              content: const Text("Are you sure you want to logout?"),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                                TextButton(
                                  onPressed: () {
                                    authCtx.logout();
                                    Navigator.pop(context);
                                  },
                                  child: const Text("Logout", style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );
                        } else {
                          Navigator.pushNamed(context, '/login');
                        }
                      },
                      child: Icon(hasUser ? Icons.logout : Icons.account_circle_outlined, size: 24, color: const Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
            ),

            // Row 2: Search Bar (Large Orange Border)
            // Always stays visible when scrolled
            if (!widget.hideSearchBar)
              Padding(
                padding: EdgeInsets.fromLTRB(16, isScrolled ? 8 : 0, 16, 12),
                child: Row(
                  children: [
                    if (ModalRoute.of(context)?.settings.name != "/")
                      const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: MobileBackButton(size: 24),
                      ),
                    Expanded(
                      child: GestureDetector(
                        onTap: openSearchModal,
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.orange, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withValues(alpha: 0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              const Icon(Icons.camera_alt_outlined, size: 22, color: Color(0xFF94A3B8)),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  "Search products, stores...",
                                  style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                                ),
                              ),
                              const Icon(Icons.mic_none, size: 22, color: Color(0xFF94A3B8)),
                              const SizedBox(width: 12),
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.search, color: Colors.white, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isScrolled) ...[
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/checkout'),
                        child: Badge(
                          count: cartCount,
                          child: const Icon(Icons.shopping_cart_outlined, size: 24, color: Color(0xFF475569)),
                        ),
                      ),
                    ]
                  ],
                ),
              ),

            // Row 3: Tabs (All Products | All Stores)
            if (!widget.hideTabsRow)
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTab(
                        context,
                        label: "All Products",
                        isActive: isProductsActive,
                        onTap: () => Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false),
                      ),
                    ),
                    Container(width: 1, height: 20, color: Colors.grey.shade200),
                    Expanded(
                      child: _buildTab(
                        context,
                        label: "All Stores",
                        isActive: isSellersActive,
                        onTap: () => Navigator.pushReplacementNamed(context, '/suppliers'),
                      ),
                    ),
                  ],
                ),
              ),

            // Row 4: Categories (Sub-tabs)
            if (widget.showCategories)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: isScrolled ? 42 : 95,
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
                ),
                clipBehavior: Clip.hardEdge,
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: isScrolled ? 0 : 12),
                  alignment: isScrolled ? Alignment.bottomCenter : Alignment.center,
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: CategoryCirclesRow(
                        items: constantCategories,
                        isScrolled: isScrolled,
                        activeKey: widget.activeCategoryKey,
                        onCategorySelected: widget.onCategorySelected,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(BuildContext context, {required String label, required bool isActive, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
              color: isActive ? Colors.orange : const Color(0xFF64748B),
            ),
          ),
          const Spacer(),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 2,
            width: isActive ? 60 : 0,
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// Modals below
// ----------------------------------------------------

class MobileLocationModal extends StatefulWidget {
  const MobileLocationModal({super.key});

  @override
  State<MobileLocationModal> createState() => _MobileLocationModalState();
}

class _MobileLocationModalState extends State<MobileLocationModal> {
  final TextEditingController _controller = TextEditingController();
  bool getting = false;

  @override
  Widget build(BuildContext context) {
    final locationCtx = context.watch<LocationContext>();
    final displayLocation = locationCtx.displayLocation;
    final suggestions = locationCtx.suggestions;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 48,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 18, color: Colors.orange),
                    const SizedBox(width: 8),
                    Text(
                      "Select Delivery Location",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, size: 20, color: Colors.grey.shade500),
                  splashRadius: 20,
                ),
              ],
            ),
          ),
          
          if (displayLocation.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4), // green-50
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDCFCE7)), // green-100
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 14, color: Color(0xFF16A34A)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Current: $displayLocation",
                        style: const TextStyle(fontSize: 12, color: Color(0xFF15803D), fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
          // Search Input
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _controller,
              onChanged: (val) {
                locationCtx.fetchLocationSuggestions(val);
              },
              decoration: InputDecoration(
                hintText: "Search area, street, landmark...",
                prefixIcon: Icon(Icons.search, size: 20, color: Colors.grey.shade400),
                suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close, size: 16, color: Colors.grey.shade400),
                      onPressed: () {
                        _controller.clear();
                        locationCtx.fetchLocationSuggestions("");
                      },
                    )
                  : null,
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Colors.orange, width: 2),
                ),
              ),
            ),
          ),
          
          // Current Location Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: InkWell(
              onTap: () async {
                if (getting || !locationCtx.isLoaded) return;
                setState(() => getting = true);
                try {
                  await locationCtx.onAllowLocation();
                  if (context.mounted) Navigator.of(context).pop();
                } catch (e) {
                  // Error handled in context
                } finally {
                  if (mounted) setState(() => getting = false);
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF), // blue-50
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: getting 
                         ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
                         : const Icon(Icons.my_location, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            getting ? "Detecting..." : "Use Current Location",
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                          ),
                          const Text(
                            "Using GPS",
                            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 20, color: Color(0xFF9CA3AF)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Results
          Expanded(
            child: suggestions.isNotEmpty
              ? ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: suggestions.length,
                  separatorBuilder: (context, index) => const Divider(height: 1, indent: 68),
                  itemBuilder: (context, i) {
                    final s = suggestions[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED), // orange-50
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.map_outlined, size: 18, color: Colors.orange),
                      ),
                      title: Text(
                        s, 
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: const Text(
                        "Location Suggestion", 
                        style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)), 
                        maxLines: 2, 
                        overflow: TextOverflow.ellipsis
                      ),
                      onTap: () {
                        locationCtx.onLocationSelect(s);
                        Navigator.pop(context);
                      },
                    );
                  },
                )
              : _controller.text.trim().isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(Icons.location_off_outlined, size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text("No locations found", style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text("Start typing to search", style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                  ),
          ),
        ],
      ),
    );
  }
}

class MobileSearchModal extends StatefulWidget {
  final Function(String)? onSearch;

  const MobileSearchModal({super.key, this.onSearch});

  @override
  State<MobileSearchModal> createState() => _MobileSearchModalState();
}

class _MobileSearchModalState extends State<MobileSearchModal> {
  String searchText = "";
  String activeSearchMode = "products";
  bool isLoading = false;
  
  List<dynamic> suggestions = [];
  List<dynamic> products = [];
  List<dynamic> suppliers = [];
  List<dynamic> trendingKeywords = [];
  List<dynamic> recentSearches = [];
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  
  @override
  void initState() {
    super.initState();
    _loadRecentSearches();
    _fetchTrendingKeywords();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString("recentSearches");
    if (saved != null) {
      try {
        setState(() {
          recentSearches = jsonDecode(saved).take(5).toList();
        });
      } catch (e) {
        // Ignore
      }
    }
  }

  Future<void> _fetchTrendingKeywords() async {
    try {
      final res = await Api.get('/api/search/trending?limit=8');
      if (mounted && res != null && res['success'] == true) {
        setState(() {
          trendingKeywords = res['data']['keywords'] ?? [];
        });
      }
    } catch (e) {
      // Default trending if fetch fails
      setState(() {
        trendingKeywords = [
          {'name': 'Biryani'}, {'name': 'Pizza'}, {'name': 'Medicines'}, {'name': 'Grocery'}
        ];
      });
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      searchText = query;
    });
    
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (query.isNotEmpty) {
        _fetchSuggestions(query);
      } else {
        setState(() {
          suggestions = [];
          products = [];
          suppliers = [];
        });
      }
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    setState(() => isLoading = true);
    try {
      final type = activeSearchMode == "suppliers" ? "suppliers" : "products";
      final data = await Api.get('/api/search/autocomplete?query=${Uri.encodeComponent(query)}&type=$type&limit=10');
      
      if (data != null && data['success'] == true) {
        setState(() {
          suggestions = data['data']['suggestions'] ?? [];
          products = data['data']['products'] ?? [];
          suppliers = data['data']['suppliers'] ?? [];
        });
      }
    } catch (e) {
      // Error handled by Api.get toast or ignored for silent autocomplete
    } finally {
      setState(() => isLoading = false);
    }
  }

  void submitSearch(String text) async {
    if (text.trim().isEmpty) return;
    
    // Save to recents
    final prefs = await SharedPreferences.getInstance();
    List<String> updated = [text.trim(), ...recentSearches.where((s) => s != text.trim()).cast<String>()].take(5).toList();
    await prefs.setString("recentSearches", jsonEncode(updated));
    
    if (mounted) {
      if (widget.onSearch != null) widget.onSearch!(text.trim());
      Navigator.pop(context);
      
      // Navigate mapping
      if (activeSearchMode == 'suppliers') {
        Navigator.pushNamed(context, '/suppliers', arguments: {'search': text.trim()});
      } else {
        Navigator.pushNamed(context, '/products/category', arguments: {'search': text.trim()});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool hasResults = suggestions.isNotEmpty || products.isNotEmpty || suppliers.isNotEmpty;
    bool showDefault = searchText.trim().isEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left, size: 28, color: Color(0xFF374151)),
                    splashRadius: 24,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6), // gray-100
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search, size: 18, color: Color(0xFF9CA3AF)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              autofocus: true,
                              onChanged: _onSearchChanged,
                              onSubmitted: submitSearch,
                              decoration: InputDecoration(
                                hintText: activeSearchMode == "suppliers" ? "Search stores..." : "Search products...",
                                border: InputBorder.none,
                                hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
                                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                            ),
                          ),
                          if (searchText.isNotEmpty)
                            IconButton(
                              onPressed: () {
                                _controller.clear();
                                _onSearchChanged("");
                              },
                              icon: const Icon(Icons.close, size: 16, color: Color(0xFF9CA3AF)),
                              splashRadius: 16,
                            ),
                          IconButton(
                            onPressed: () {
                              // Voice search placeholder
                            },
                            icon: const Icon(Icons.mic, size: 18, color: Color(0xFF6B7280)),
                            splashRadius: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Mode Toggle
            Container(
              padding: const EdgeInsets.all(16),
              color: const Color(0xFFFFF7ED), // orange-50
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "SEARCH IN",
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFEA580C), letterSpacing: 1),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModeTab(
                          label: "Products",
                          mode: "products",
                          icon: Icons.inventory_2_outlined,
                          activeColor: const Color(0xFFF97316),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildModeTab(
                          label: "Stores",
                          mode: "suppliers",
                          icon: Icons.storefront_outlined,
                          activeColor: const Color(0xFF3B82F6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Results
            Expanded(
              child: isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF97316)),
                        SizedBox(height: 16),
                        Text("Searching...", style: TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
                      ],
                    ),
                  )
                : showDefault
                  ? _buildDefaultState()
                  : hasResults
                    ? _buildResultsList()
                    : _buildEmptyState(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeTab({required String label, required String mode, required IconData icon, required Color activeColor}) {
    bool isActive = activeSearchMode == mode;
    return InkWell(
      onTap: () {
        setState(() => activeSearchMode = mode);
        if (searchText.isNotEmpty) _fetchSuggestions(searchText);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? activeColor : const Color(0xFFE5E7EB), width: 2),
          boxShadow: isActive ? [BoxShadow(color: activeColor.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isActive ? Colors.white : const Color(0xFF374151)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.white : const Color(0xFF374151),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultState() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (recentSearches.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.history, size: 16, color: Color(0xFF9CA3AF)),
                  SizedBox(width: 8),
                  Text("RECENT", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 0.5)),
                ],
              ),
              TextButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('recentSearches');
                  setState(() => recentSearches = []);
                },
                child: const Text("Clear All", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFF97316))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: recentSearches.map((s) => _buildChip(s.toString(), Icons.access_time, () => submitSearch(s.toString()))).toList(),
          ),
          const SizedBox(height: 24),
        ],
        if (trendingKeywords.isNotEmpty) ...[
          const Row(
            children: [
              Icon(Icons.trending_up, size: 16, color: Color(0xFF9CA3AF)),
              SizedBox(width: 8),
              Text("TRENDING", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 0.5)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: trendingKeywords.map((k) => _buildChip(k['name'].toString(), Icons.search, () => submitSearch(k['name'].toString()))).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildChip(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF9CA3AF)),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF374151))),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsList() {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (suggestions.isNotEmpty) ...[
          _buildSectionHeader("SUGGESTIONS", const Color(0xFFF9FAFB)),
          ...suggestions.take(6).map((s) => ListTile(
            leading: const Icon(Icons.search, size: 18, color: Color(0xFF9CA3AF)),
            title: HighlightedText(
              text: s.toString(),
              query: searchText,
              style: const TextStyle(fontSize: 14, color: Color(0xFF374151)),
              highlightStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFEA580C)),
            ),
            trailing: const Icon(Icons.arrow_outward, size: 14, color: Color(0xFFD1D5DB)),
            onTap: () => submitSearch(s.toString()),
          )),
        ],
        if (products.isNotEmpty && activeSearchMode != "suppliers") ...[
          _buildSectionHeader("PRODUCTS", const Color(0xFFFFF7ED), count: products.length),
          ...products.take(5).map((p) => ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ImageUtils.buildImage(
                (p['photos'] != null && p['photos'].isNotEmpty) ? p['photos'][0] : '',
                width: 48, height: 48, fit: BoxFit.cover,
                errorWidget: Container(width: 48, height: 48, color: const Color(0xFFF3F4F6), child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF9CA3AF))),
              ),
            ),
            title: Text(p['name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                children: [
                  TextSpan(text: "₹${p['price']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEA580C))),
                  if (p['restaurantName'] != null) TextSpan(text: " • ${p['restaurantName']}"),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFFD1D5DB)),
            onTap: () => submitSearch(p['name']),
          )),
        ],
        if (suppliers.isNotEmpty) ...[
          _buildSectionHeader("STORES", const Color(0xFFEFF6FF), count: suppliers.length),
          ...suppliers.take(4).map((s) => ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ImageUtils.buildImage(
                s['logo'] ?? '',
                width: 48, height: 48, fit: BoxFit.cover,
                errorWidget: Container(width: 48, height: 48, color: const Color(0xFFDBEAFE), child: const Icon(Icons.storefront, color: Color(0xFF3B82F6))),
              ),
            ),
            title: Text(s['name'] ?? s['businessName'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Row(
              children: [
                if (s['category'] != null) Text(s['category'], style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                if (s['rating'] != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.star, size: 12, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 2),
                  Text(s['rating'].toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B))),
                ],
              ],
            ),
            trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFFD1D5DB)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/products/category', arguments: {
                'type': s['businessType'] ?? s['category'] ?? 'grocery',
                'sellerId': s['_id']
              });
            },
          )),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color bgColor, {int? count}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: bgColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 0.5)),
          if (count != null) Text("$count found", style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
      child: Column(
        children: [
          const Icon(Icons.search_off_outlined, size: 64, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          const Text("No results found", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF374151))),
          const SizedBox(height: 8),
          Text(
            'Try a different search term for "$searchText"',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
          ),
        ],
      ),
    );
  }
}

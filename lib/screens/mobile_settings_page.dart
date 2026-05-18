import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api/api.dart';
import '../context/auth_context.dart';
import '../context/wishlist_context.dart';
import '../context/saved_stores_context.dart';
import 'mobile_profile_page.dart';
import 'mobile_coupons_page.dart';
import '../widgets/mobile_bottom_nav.dart';


class MobileSettingsPage extends StatefulWidget {
  static const routeName = '/account/profile';
  const MobileSettingsPage({super.key});

  @override
  State<MobileSettingsPage> createState() => _MobileSettingsPageState();
}

class _MobileSettingsPageState extends State<MobileSettingsPage> {
  Map<String, dynamic>? profile;
  List<dynamic> addresses = [];
  int ordersCount = 0;
  bool profileLoading = true;
  bool addressesLoading = true;
  bool ordersLoading = true;
  bool isLoggingOut = false;
  String activeLanguage = "en"; // Default

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      profileLoading = true;
      addressesLoading = true;
      ordersLoading = true;
    });

    try {
      final results = await Future.wait([
        Api.get('/api/auth/profile'),
        Api.get('/api/customer-address'),
        Api.get('/api/orders/customer/count'),
      ]);

      if (mounted) {
        setState(() {
          profile = results[0];
          profileLoading = false;

          addresses = results[1] is List ? results[1] : [];
          addressesLoading = false;

          ordersCount = results[2]?['count'] ?? 0;
          ordersLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          profileLoading = false;
          addressesLoading = false;
          ordersLoading = false;
        });
      }
    }
  }

  Map<String, dynamic>? get _primaryAddress =>
      addresses.firstWhere((a) => a['isDefault'] == true, orElse: () => addresses.isNotEmpty ? addresses[0] : null);

  String _formatAddressPreview(Map<String, dynamic>? address) {
    if (address == null) return "No saved addresses";
    final parts = [address['street'], address['city'], address['state'], address['country']]
        .where((p) => p != null && p.toString().isNotEmpty)
        .join(", ");
    return parts.isEmpty ? "Address details unavailable" : parts;
  }


  void _showLanguageSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _LanguageBottomSheet(
        activeLanguage: activeLanguage,
        onSelect: (code) {
          setState(() => activeLanguage = code);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _handleLogout() async {
    setState(() => isLoggingOut = true);
    try {
      await Provider.of<AuthContext>(context, listen: false).logout();
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to logout")));
    } finally {
      if (mounted) setState(() => isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistContext>();
    final savedStores = context.watch<SavedStoresContext>();

    final subLabel = profile?['phone'] ?? profile?['email'] ?? "Account";
    final avatar = profile?['image'];

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.pushReplacementNamed(context, '/');
              }
            },
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), shape: BoxShape.circle),
              child: const Icon(LucideIcons.arrowLeft, size: 16, color: Color(0xFF475569)),
            ),
          ),
        ),
        title: const Text("Settings", style: TextStyle(color: Color(0xFF0F172A), fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      bottomNavigationBar: const MobileBottomNav(activeKey: 'profile'),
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
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Profile Card
            _buildSection(
              child: InkWell(
                onTap: () => Navigator.pushNamed(context, MobileProfilePage.routeName),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 44, height: 44,
                            decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                            clipBehavior: Clip.antiAlias,
                            child: avatar != null ? Image.network(avatar, fit: BoxFit.cover) : const Icon(LucideIcons.userCircle2, size: 24, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(profileLoading ? "Loading profile..." : (profile?['username'] ?? "Profile"), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                                Text(subLabel.toString(), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Row(
                      children: [
                        Text("Profile", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                        SizedBox(width: 8),
                        Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF64748B)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            // Quick Actions
            _buildSection(
              child: Row(
                children: [
                  _buildQuickAction(LucideIcons.package, "My Orders", ordersLoading ? null : ordersCount.toString(), () => Navigator.pushNamed(context, '/account/orders')),
                  const SizedBox(width: 8),
                  _buildQuickAction(LucideIcons.store, "Saved Stores", savedStores.isLoading ? null : savedStores.savedStores.length.toString(), () => Navigator.pushNamed(context, '/account/saved-stores')),
                  const SizedBox(width: 8),
                  _buildQuickAction(LucideIcons.heart, "Wishlist", wishlist.isLoading ? null : wishlist.count.toString(), () => Navigator.pushNamed(context, '/account/wishlist')),
                ],
              ),
            ),

            const SizedBox(height: 12),
            // Delivery Address
            _buildSection(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("YOUR DELIVERY ADDRESS", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B))),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/account/address'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFF8F8F7), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Container(
                            width: 32, height: 32,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(LucideIcons.mapPin, size: 16, color: Color(0xFF334155)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(addressesLoading ? "Loading address..." : (_primaryAddress?['fullName'] ?? _primaryAddress?['city'] ?? "Add your address"), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                                const SizedBox(height: 4),
                                Text(_formatAddressPreview(_primaryAddress), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                                const SizedBox(height: 4),
                                Text("${addresses.length} saved address${addresses.length == 1 ? "" : "es"}", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8))),
                              ],
                            ),
                          ),
                          const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            // Information Section
            _buildSection(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("YOUR INFORMATION", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B))),
                  const SizedBox(height: 12),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: const Color(0xFFF8F8F7), borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        _buildInfoItem(LucideIcons.package, "Your Refunds", () => Navigator.pushNamed(context, '/account/refunds')),
                        _buildInfoItem(LucideIcons.shoppingBag, "Shopping List", () => Navigator.pushNamed(context, '/account/shopping-list')),
                        _buildInfoItem(LucideIcons.heart, "Saved for later", () => Navigator.pushNamed(context, '/account/saved-for-later')),
                        _buildInfoItem(LucideIcons.languages, "Language", () => _showLanguageSheet(), subtitle: "Current: ${activeLanguage == "te" ? "Telugu" : "English"}"),
                        _buildInfoItem(LucideIcons.truck, "Track Order", () => Navigator.pushNamed(context, '/account/track-order')),
                        _buildInfoItem(LucideIcons.gift, "Suggest Products", () => Navigator.pushNamed(context, '/account/suggest-products')),
                        _buildInfoItem(LucideIcons.fileText, "Invoices", () => Navigator.pushNamed(context, '/account/invoices')),
                        _buildInfoItem(LucideIcons.shield, "Privacy Policy", () => Navigator.pushNamed(context, '/privacy-policy')),
                        _buildInfoItem(LucideIcons.fileText, "Terms & Condition", () => Navigator.pushNamed(context, '/terms-of-service')),
                        _buildInfoItem(LucideIcons.fileText, "Refund Policy", () => Navigator.pushNamed(context, '/refund-policy')),
                        _buildInfoItem(LucideIcons.fileText, "Cancellation Policy", () => Navigator.pushNamed(context, '/cancellation-policy')),
                        _buildInfoItem(LucideIcons.fileText, "About us", () => Navigator.pushNamed(context, '/about-us')),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            // Logout Button
            _buildSection(
              child: InkWell(
                onTap: isLoggingOut ? null : _handleLogout,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 32, height: 32,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: isLoggingOut ? const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.logOut, size: 16, color: Color(0xFF334155)),
                      ),
                      const SizedBox(width: 12),
                      Text(isLoggingOut ? "Logging out..." : "Logout", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),
            // More Section
            _buildSection(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("MORE", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B))),
                  const SizedBox(height: 12),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: const Color(0xFFF8F8F7), borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        _buildMoreItem("Become a Store / Restaurant Partner", () => launchUrl(Uri.parse("http://business.shopatb2b.com/"), mode: LaunchMode.externalApplication)),
                        _buildMoreItem("Become a Delivery Partner", () => launchUrl(Uri.parse("https://delivery.shopatb2b.com/"), mode: LaunchMode.externalApplication)),
                        _buildMoreItem("Coupons", () => Navigator.pushNamed(context, MobileCouponsPage.routeName)),
                        _buildMoreItem("Request for Quotation", () => Navigator.pushNamed(context, '/my-requests')),
                        _buildMoreItem("Tax information", () => Navigator.pushNamed(context, '/payment')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildSection({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: child,
    );
  }

  Widget _buildQuickAction(IconData icon, String label, String? value, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFFF8F8F7), borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              Container(
                width: 36, height: 36,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: const Color(0xFF334155)),
              ),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
              const SizedBox(height: 4),
              if (value == null)
                const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Text(value, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, VoidCallback onTap, {String? subtitle}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFECECEC)))),
        child: Row(
          children: [
            Container(
              width: 32, height: 32,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: const Color(0xFF334155)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1E293B))),
                  if (subtitle != null) Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreItem(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFECECEC)))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1E293B))),
            const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

class _LanguageBottomSheet extends StatelessWidget {
  final String activeLanguage;
  final Function(String) onSelect;

  const _LanguageBottomSheet({required this.activeLanguage, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 24),
          const Text("Select Language", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF121212))),
          const SizedBox(height: 16),
          _buildOption("en", "English"),
          _buildOption("te", "తెలుగు"),
        ],
      ),
    );
  }

  Widget _buildOption(String code, String label) {
    final selected = activeLanguage == code;
    return InkWell(
      onTap: () => onSelect(code),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Container(
              width: 24, height: 24,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFF0B7CFF), width: 3)),
              child: selected ? Container(decoration: const BoxDecoration(color: Color(0xFF0B7CFF), shape: BoxShape.circle)) : null,
            ),
            const SizedBox(width: 24),
            Text(label, style: TextStyle(fontSize: 18, fontWeight: selected ? FontWeight.bold : FontWeight.w500, color: selected ? const Color(0xFF0B7CFF) : const Color(0xFF4A4A4A))),
          ],
        ),
      ),
    );
  }
}

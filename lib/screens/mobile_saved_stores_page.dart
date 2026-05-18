import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../context/saved_stores_context.dart';

class MobileSavedStoresPage extends StatefulWidget {
  static const routeName = '/account/saved-stores';
  const MobileSavedStoresPage({super.key});

  @override
  State<MobileSavedStoresPage> createState() => _MobileSavedStoresPageState();
}

class _MobileSavedStoresPageState extends State<MobileSavedStoresPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<SavedStoresContext>().fetchSavedStores();
    });
  }

  String _getAddressText(Map<String, dynamic> store) {
    final address = store['address'];
    if (address == null) return "Address not available";
    if (address is String) return address.trim().isEmpty ? "Address not available" : address.trim();
    if (address['formatted'] != null) return address['formatted'].toString().trim();

    final parts = [
      address['streetAddress'] ?? address['street'] ?? address['line1'],
      address['city'] ?? address['town'],
      address['state'],
      address['pinCode'] ?? address['pincode'],
    ].where((part) => part != null && part.toString().trim().isNotEmpty).toList();

    return parts.isEmpty 
        ? (address['fullAddress'] ?? address['locality'] ?? "Address not available") 
        : parts.join(", ");
  }

  void _openStore(BuildContext context, Map<String, dynamic> store) {
    final routeType = (store['type'] ?? "restaurant").toString().toLowerCase();
    // In mobile, we typically navigate directly. Subdomain logic is for web.
    Navigator.pushNamed(context, '/$routeType/${store['_id']}', arguments: {
      "restaurant": store,
      "fromSuppliers": true,
    });
  }

  @override
  Widget build(BuildContext context) {
    final savedStoresContext = context.watch<SavedStoresContext>();
    final savedStores = savedStoresContext.savedStores;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), shape: BoxShape.circle),
              child: const Icon(LucideIcons.arrowLeft, size: 16, color: Color(0xFF475569)),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Saved Stores", style: TextStyle(color: Color(0xFF0F172A), fontSize: 16, fontWeight: FontWeight.bold)),
            Text("${savedStores.length} saved store${savedStores.length == 1 ? "" : "s"}", style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
          ],
        ),
      ),
      body: savedStores.isEmpty 
          ? _buildEmptyState(context) 
          : _buildSavedStoresList(context, savedStores, savedStoresContext),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
              child: const Icon(LucideIcons.store, size: 36, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 20),
            const Text("No saved stores yet", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            const SizedBox(height: 8),
            const Text(
              "Save your favourite stores here so you can jump back to them quickly anytime.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 14, height: 1.6),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/suppliers'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0B7CFF), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text("Explore Stores", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text("Back to Account", style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedStoresList(BuildContext context, List<dynamic> stores, SavedStoresContext provider) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: stores.length,
      itemBuilder: (context, index) {
        final store = stores[index] as Map<String, dynamic>;
        final imageUrl = store['imageUrl'];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: Column(
            children: [
              // Image Section
              Stack(
                children: [
                  Container(
                    height: 96,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      child: imageUrl != null
                          ? Image.network(imageUrl, width: double.infinity, height: 96, fit: BoxFit.cover)
                          : Container(
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                              child: const Icon(LucideIcons.store, size: 40, color: Color(0xFF94A3B8)),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(height: 64, decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent], begin: Alignment.bottomCenter, end: Alignment.topCenter))),
                  ),
                  Positioned(
                    top: 10, right: 10,
                    child: InkWell(
                      onTap: () => provider.removeSavedStore(store['_id']),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.95), shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 20, offset: const Offset(0, 8))]),
                        child: const Icon(LucideIcons.heart, size: 14, color: Color(0xFFEF4444), fill: 1.0),
                      ),
                    ),
                  ),
                ],
              ),
              // Content Section
              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(store['name'] ?? "", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(20)),
                                child: Text((store['type'] ?? "store").toString().toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => _openStore(context, store),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE2E8F0))),
                            child: const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF64748B)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(LucideIcons.mapPin, size: 14, color: Color(0xFF64748B)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_getAddressText(store), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.6)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _openStore(context, store),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: const Text("Visit Store", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

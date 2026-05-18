import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../api/api.dart';
import '../context/auth_context.dart';

class MobileInvoicesPage extends StatefulWidget {
  const MobileInvoicesPage({super.key});

  @override
  State<MobileInvoicesPage> createState() => _MobileInvoicesPageState();
}

class _MobileInvoicesPageState extends State<MobileInvoicesPage> {
  List<dynamic> _orders = [];
  bool _loading = true;
  int _visibleCount = 5;
  bool _isLoadingMore = false;

  final int initialOrdersCount = 5;
  final int loadMoreCount = 5;

  @override
  void initState() {
    super.initState();
    _checkAuthAndFetch();
  }

  Future<void> _checkAuthAndFetch() async {
    final authCtx = Provider.of<AuthContext>(context, listen: false);
    if (!authCtx.isAuthenticated) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    await _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    try {
      final response = await Api.get('/api/orders/order-history');
      if (mounted) {
        setState(() {
          _orders = (response is List) ? response : (response?['orders'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Fetch orders error: $e');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to fetch invoices')),
        );
      }
    }
  }

  void _handleShowMore() {
    setState(() => _isLoadingMore = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _visibleCount = (_visibleCount + loadMoreCount).clamp(0, _orders.length);
          _isLoadingMore = false;
        });
      }
    });
  }

  void _handleToggleAll() {
    if (_visibleCount >= _orders.length) {
      setState(() => _visibleCount = initialOrdersCount);
    } else {
      setState(() => _visibleCount = _orders.length);
    }
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _loading = true;
      _visibleCount = initialOrdersCount;
    });
    await _fetchOrders();
  }

  @override
  Widget build(BuildContext context) {
    final visibleOrders = _orders.take(_visibleCount).toList();
    final hasMoreOrders = _visibleCount < _orders.length;
    final remainingOrders = _orders.length - _visibleCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: const Icon(Icons.arrow_back, size: 18, color: Colors.black),
            ),
          ),
        ),
        title: const Text(
          "Invoices",
          style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              // Info Section
              _buildInfoSection(),
              const SizedBox(height: 12),
              
              // Orders Section
              if (_loading)
                const _LoadingState()
              else if (_orders.isEmpty)
                const _EmptyState()
              else ...[
                Column(
                  children: visibleOrders.map((order) => _InvoiceCard(order: order)).toList(),
                ),
                
                const SizedBox(height: 12),
                
                // Show More Section
                if (_orders.length > initialOrdersCount)
                  _buildShowMoreSection(hasMoreOrders, remainingOrders),
                  
                if (!hasMoreOrders && _orders.length > initialOrdersCount)
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 24),
                    child: Text(
                      "You've reached the end - ${_orders.length} invoice${_orders.length > 1 ? 's' : ''} total",
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "YOUR INFORMATION",
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Invoices",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "View and track all your order invoices",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              if (!_loading && _orders.isNotEmpty)
                GestureDetector(
                  onTap: _handleRefresh,
                  child: Container(
                    height: 36,
                    width: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F8F7),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4),
                      ],
                    ),
                    child: const Icon(Icons.refresh, size: 18, color: Colors.black),
                  ),
                ),
            ],
          ),
          if (!_loading && _orders.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F8F7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("SHOWING", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text("${_visibleCount.clamp(0, _orders.length)} of ${_orders.length} invoices", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text("TOTAL", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text("${_orders.length}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShowMoreSection(bool hasMore, int remaining) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          if (hasMore)
            Column(
              children: [
                GestureDetector(
                  onTap: _isLoadingMore ? null : _handleShowMore,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F8F7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isLoadingMore)
                          const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.grey)))
                        else
                          const Text("Show More", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black)),
                        const SizedBox(width: 8),
                        if (!_isLoadingMore) const Icon(Icons.keyboard_arrow_down, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text("$remaining more invoice${remaining > 1 ? 's' : ''} to load", style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            )
          else
            GestureDetector(
              onTap: _handleToggleAll,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text("Show Less", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black)),
                    SizedBox(width: 8),
                    Icon(Icons.keyboard_arrow_up, size: 18),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final dynamic order;
  const _InvoiceCard({required this.order});

  Map<String, dynamic> _getStatusStyle(String status) {
    switch (status) {
      case 'ORDER_DELIVERED':
      case 'ORDER_PICKED_UP':
        return {'bg': const Color(0xFFECFDF5), 'text': const Color(0xFF059669), 'label': 'Delivered'};
      case 'CANCELLED':
        return {'bg': const Color(0xFFFFF1F2), 'text': const Color(0xFFE11D48), 'label': 'Cancelled'};
      case 'ORDER_PLACED':
        return {'bg': const Color(0xFFFFFBEB), 'text': const Color(0xFFD97706), 'label': 'Placed'};
      case 'ACCEPTED':
        return {'bg': const Color(0xFFEFF6FF), 'text': const Color(0xFF2563EB), 'label': 'Accepted'};
      case 'ORDER_DELIVERY_READY':
      case 'ORDER_PICKUP_READY':
        return {'bg': const Color(0xFFFAF5FF), 'text': const Color(0xFF9333EA), 'label': 'Ready'};
      case 'OUT_FOR_DELIVERY':
        return {'bg': const Color(0xFFECFEFF), 'text': const Color(0xFF0891B2), 'label': 'Out for Delivery'};
      default:
        return {'bg': const Color(0xFFFFFBEB), 'text': const Color(0xFFD97706), 'label': 'Placed'};
    }
  }

  String _formatItemWithQuantity(dynamic item) {
    String name = item['name'] ?? 'Unknown Item';
    int quantity = item['quantity'] ?? 1;

    if (item['sellUnit'] == 'PCS') {
      int tablets = item['tabletsSold'] ?? item['quantity'] ?? 1;
      return "$name x $tablets tablet${tablets > 1 ? 's' : ''}";
    }

    if (item['sellUnit'] == 'STRP') {
      int strips = item['quantity'] ?? 1;
      return "$name x $strips strip${strips > 1 ? 's' : ''}";
    }

    if (item['variantLabel'] != null || item['variantAttributes'] != null) {
      String variantText = item['variantLabel'] ?? (item['variantAttributes'] != null ? item['variantAttributes'].values.join(', ') : '');
      if (variantText.isNotEmpty) {
        return "$name ($variantText) x $quantity";
      }
    }

    if (item['loose'] == true && item['quantityLabel'] != null) {
      return "$name (${item['quantityLabel']}) x $quantity";
    }

    return "$name x $quantity";
  }

  int _getTotalItemsCount(List<dynamic> items) {
    return items.fold<int>(0, (total, item) {
      if (item['sellUnit'] == 'PCS') {
        return total + ((item['tabletsSold'] ?? item['quantity'] ?? 1) as num).toInt();
      }
      return total + ((item['quantity'] ?? 1) as num).toInt();
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = _getStatusStyle(order['status'] ?? "");
    final items = order['items'] as List? ?? [];
    final totalItemsCount = _getTotalItemsCount(items);
    final date = DateTime.tryParse(order['createdAt'] ?? "") ?? DateTime.now();
    final formattedDate = DateFormat('MMM d, y').format(date);
    final orderId = order['_id']?.toString() ?? "";
    final shortId = orderId.length > 6 ? orderId.substring(orderId.length - 6).toUpperCase() : orderId.toUpperCase();

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/account/orders/$orderId'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      height: 36,
                      width: 36,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8F8F7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.description_outlined, size: 18, color: Color(0xFF475569)),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("#$shortId", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(formattedDate, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: style['bg'],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    style['label'],
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: style['text']),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F8F7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...items.take(3).map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(height: 6, width: 6, decoration: const BoxDecoration(color: Color(0xFF94A3B8), shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formatItemWithQuantity(item),
                            style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  )),
                  if (items.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: Text(
                        "+${items.length - 3} more item${items.length - 3 > 1 ? 's' : ''}",
                        style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text("$totalItemsCount item${totalItemsCount > 1 ? 's' : ''}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Row(
                      children: const [
                        Icon(Icons.inventory_2_outlined, size: 14, color: Colors.grey),
                        SizedBox(width: 4),
                        Text("Invoice", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      "${order['currency'] == 'USD' ? '\$' : '₹'}${order['totalAmount']?.toStringAsFixed(2) ?? '0.00'}",
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(4, (index) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _Shimmer(height: 36, width: 36, borderRadius: 18),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        _Shimmer(height: 14, width: 80),
                        SizedBox(height: 4),
                        _Shimmer(height: 10, width: 60),
                      ],
                    ),
                  ],
                ),
                _Shimmer(height: 24, width: 60, borderRadius: 12),
              ],
            ),
            const SizedBox(height: 12),
            _Shimmer(height: 80, width: double.infinity, borderRadius: 16),
          ],
        ),
      )),
    );
  }
}

class _Shimmer extends StatelessWidget {
  final double height;
  final double width;
  final double borderRadius;
  const _Shimmer({required this.height, required this.width, this.borderRadius = 4});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFF8F8F7),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.description_outlined, size: 32, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          const Text("No invoices found", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text(
            "Your order invoices will appear here once you place an order",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

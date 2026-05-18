import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../api/api.dart';
import '../utils/image_utils.dart';
import '../widgets/mobile_navbar.dart'; // For MobileBackButton and common widgets

class MobileOrdersPage extends StatefulWidget {
  static const routeName = '/account/orders';
  const MobileOrdersPage({super.key});

  @override
  State<MobileOrdersPage> createState() => _MobileOrdersPageState();
}

class _MobileOrdersPageState extends State<MobileOrdersPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> orders = [];
  List<dynamic> returns = [];
  bool loadingOrders = true;
  bool loadingReturns = true;
  String activeStatusFilter = 'all';
  
  // Selection for bulk actions
  List<String> selectedOrderIds = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchOrders();
    _fetchReturns();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    setState(() => loadingOrders = true);
    try {
      final res = await Api.get('/api/orders/order-history');
      if (mounted) {
        setState(() {
          orders = res ?? [];
          loadingOrders = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loadingOrders = false);
    }
  }

  Future<void> _fetchReturns() async {
    setState(() => loadingReturns = true);
    try {
      final res = await Api.get('/api/returns/customer');
      if (mounted) {
        setState(() {
          returns = res ?? [];
          loadingReturns = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loadingReturns = false);
    }
  }

  void _onOrderCancel(String orderId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Cancel Order"),
        content: const Text("Are you sure you want to cancel this order? This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Keep Order")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Cancel Order", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final res = await Api.post('/api/orders/$orderId/cancel', {});
        if (res != null && res['success'] == true) {
          _fetchOrders();
        }
      } catch (e) {
        // Error handled in Api helper
      }
    }
  }

  void _openReturnDrawer(dynamic order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NewReturnBottomSheet(
        order: order,
        onSuccess: _fetchReturns,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const Padding(
          padding: EdgeInsets.all(8.0),
          child: MobileBackButton(),
        ),
        title: const Text(
          "My Orders",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.orange,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.orange,
          tabs: const [
            Tab(text: "Orders"),
            Tab(text: "Returns"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOrdersList(),
          _buildReturnsList(),
        ],
      ),
      floatingActionButton: selectedOrderIds.isNotEmpty 
        ? _buildBulkActionBar()
        : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildOrdersList() {
    if (loadingOrders) {
      return const Center(child: CircularProgressIndicator(color: Colors.orange));
    }

    if (orders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.shopping_bag_outlined,
        title: "No orders yet",
        subtitle: "When you place your first order, it will appear here for you to track.",
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return OrderCard(
          order: order,
          onCancel: () => _onOrderCancel(order['_id']),
          onReturn: () => _openReturnDrawer(order),
          onSelect: (val) {
            setState(() {
              if (val) {
                selectedOrderIds.add(order['_id']);
              } else {
                selectedOrderIds.remove(order['_id']);
              }
            });
          },
          isSelected: selectedOrderIds.contains(order['_id']),
          existingReturn: returns.firstWhere(
            (r) => r['orderId'] == order['_id'] || (r['orderId'] is Map && r['orderId']['_id'] == order['_id']),
            orElse: () => null,
          ),
        );
      },
    );
  }

  Widget _buildReturnsList() {
    if (loadingReturns) {
      return const Center(child: CircularProgressIndicator(color: Colors.orange));
    }

    if (returns.isEmpty) {
      return _buildEmptyState(
        icon: Icons.assignment_return_outlined,
        title: "No returns yet",
        subtitle: "When you request a return, it will appear here.",
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: returns.length,
      itemBuilder: (context, index) {
        final returnReq = returns[index];
        return ReturnCard(returnReq: returnReq);
      },
    );
  }

  Widget _buildEmptyState({required IconData icon, required String title, required String subtitle}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
              child: Icon(icon, size: 48, color: Colors.grey.shade300),
            ),
            const SizedBox(height: 24),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacementNamed(context, '/'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Start Shopping"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBulkActionBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.check_box, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "${selectedOrderIds.length} Selected",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => selectedOrderIds = []),
            child: const Text("Clear", style: TextStyle(color: Colors.white70)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              // Buy again for multiple orders logic
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text("Buy Again", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  final dynamic order;
  final VoidCallback onCancel;
  final VoidCallback onReturn;
  final Function(bool) onSelect;
  final bool isSelected;
  final dynamic existingReturn;

  const OrderCard({
    super.key,
    required this.order,
    required this.onCancel,
    required this.onReturn,
    required this.onSelect,
    required this.isSelected,
    this.existingReturn,
  });

  @override
  Widget build(BuildContext context) {
    final status = order['status'];
    final isDelivered = status == 'ORDER_DELIVERED' || status == 'ORDER_PICKED_UP';
    final isCancelled = status == 'CANCELLED';
    final canCancel = status == 'ORDER_PLACED' || status == 'ACCEPTED';
    
    final statusColor = _getStatusColor(status);
    final statusLabel = _getStatusLabel(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        border: isSelected ? Border.all(color: Colors.green, width: 2) : null,
      ),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/account/track-order', arguments: {'orderId': order['_id']}),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Checkbox(
                    value: isSelected,
                    onChanged: (val) => onSelect(val ?? false),
                    activeColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusLabel,
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          "Order ID: #${order['_id'].toString().substring(order['_id'].toString().length - 6).toUpperCase()}",
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DateFormat('d MMM, h:mm a').format(DateTime.parse(order['createdAt'])),
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                      ),
                      const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Images
                  SizedBox(
                    height: 56,
                    child: ListView.builder(
                      shrinkWrap: true,
                      scrollDirection: Axis.horizontal,
                      itemCount: (order['items'] as List).take(3).length,
                      itemBuilder: (context, i) {
                        final item = order['items'][i];
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ImageUtils.buildImage(
                              item['image'] ?? item['photo'] ?? '',
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if ((order['items'] as List).length > 3)
                    Container(
                      width: 40,
                      height: 56,
                      alignment: Alignment.center,
                      child: Text("+${(order['items'] as List).length - 3}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "₹${order['totalAmount'].toStringAsFixed(2)}",
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                      ),
                      if (order['savings'] != null && order['savings'] > 0)
                        Text(
                          "Saved ₹${order['savings'].toStringAsFixed(2)}",
                          style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
              child: Row(
                children: [
                  if (canCancel)
                    Expanded(
                      child: _ActionBtn(
                        label: "Cancel Order",
                        icon: Icons.close,
                        color: Colors.red.shade50,
                        textColor: Colors.red,
                        onTap: onCancel,
                      ),
                    ),
                  if (isDelivered && existingReturn == null) ...[
                    Expanded(
                      child: _ActionBtn(
                        label: "Reorder",
                        icon: Icons.refresh,
                        color: Colors.green.shade50,
                        textColor: Colors.green,
                        onTap: () {
                          // Reorder logic
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionBtn(
                        label: "Return",
                        icon: Icons.keyboard_return,
                        color: Colors.orange.shade50,
                        textColor: Colors.orange,
                        onTap: onReturn,
                      ),
                    ),
                  ],
                  if (existingReturn != null)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.assignment_return, size: 14, color: Colors.blue),
                            const SizedBox(width: 4),
                            Text(
                              "Return ${existingReturn['status']}",
                              style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (status == 'PENDING_CONFIRMATION')
                    Expanded(
                      child: _ActionBtn(
                        label: "Pending Confirmation",
                        icon: Icons.timer_outlined,
                        color: Colors.amber.shade50,
                        textColor: Colors.amber.shade700,
                        onTap: null,
                      ),
                    ),
                  if (isCancelled)
                    Expanded(
                      child: _ActionBtn(
                        label: "Cancelled",
                        icon: Icons.cancel_outlined,
                        color: Colors.red.shade50,
                        textColor: Colors.red.shade300,
                        onTap: null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'ORDER_PLACED': return Colors.blue;
      case 'ACCEPTED': return Colors.indigo;
      case 'ORDER_DELIVERY_READY':
      case 'ORDER_PICKUP_READY': return Colors.purple;
      case 'OUT_FOR_DELIVERY': return Colors.orange;
      case 'ORDER_DELIVERED':
      case 'ORDER_PICKED_UP': return Colors.green;
      case 'CANCELLED': return Colors.red;
      default: return Colors.blue;
    }
  }

  String _getStatusLabel(String status) {
    return status.replaceAll('_', ' ').split(' ').map((s) => s[0] + s.substring(1).toLowerCase()).join(' ');
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final VoidCallback? onTap;

  const _ActionBtn({required this.label, required this.icon, required this.color, required this.textColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class ReturnCard extends StatelessWidget {
  final dynamic returnReq;

  const ReturnCard({super.key, required this.returnReq});

  @override
  Widget build(BuildContext context) {
    final status = returnReq['status'];
    final items = returnReq['items'] as List;
    final photos = returnReq['photos'] as List;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.rotate_left, color: Colors.orange, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items.map((i) => i['name']).join(', '),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        "#${returnReq['_id'].toString().substring(returnReq['_id'].toString().length - 8).toUpperCase()}",
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              _ReturnStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 12),
          if (returnReq['refundAmount'] != null && returnReq['refundAmount'] > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade100)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Refund Amount", style: TextStyle(color: Colors.green, fontWeight: FontWeight.w500, fontSize: 12)),
                  Text("₹${returnReq['refundAmount']}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            "Reason: ${returnReq['reason'].toString().replaceAll('_', ' ')}",
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          if (returnReq['reasonNote'] != null && returnReq['reasonNote'].isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(returnReq['reasonNote'], style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                itemBuilder: (context, i) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ImageUtils.buildImage(photos[i], fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReturnStatusBadge extends StatelessWidget {
  final String status;
  const _ReturnStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'requested': color = Colors.amber; break;
      case 'approved': color = Colors.blue; break;
      case 'rejected': color = Colors.red; break;
      case 'refunded':
      case 'completed': color = Colors.green; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class NewReturnBottomSheet extends StatefulWidget {
  final dynamic order;
  final VoidCallback onSuccess;

  const NewReturnBottomSheet({super.key, required this.order, required this.onSuccess});

  @override
  State<NewReturnBottomSheet> createState() => _NewReturnBottomSheetState();
}

class _NewReturnBottomSheetState extends State<NewReturnBottomSheet> {
  final List<dynamic> selectedItems = [];
  String reason = "";
  String reasonNote = "";
  String refundMethod = "original_payment";
  final List<XFile> photos = [];
  bool submitting = false;

  final List<Map<String, String>> returnReasons = [
    {"value": "damaged", "label": "Item arrived damaged or broken"},
    {"value": "wrong_item", "label": "Wrong item was delivered"},
    {"value": "not_as_described", "label": "Item doesn't match description"},
    {"value": "missing_parts", "label": "Parts or accessories missing"},
    {"value": "other", "label": "Other reason"},
  ];

  @override
  Widget build(BuildContext context) {
    final returnableItems = (widget.order['items'] as List).where((i) => i['returnPolicy']?['isReturnable'] == true).toList();

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(margin: const EdgeInsets.only(top: 12, bottom: 8), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Request Return", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Items
                  const Text("Select Items to Return", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 12),
                  ...returnableItems.map((item) {
                    final isSelected = selectedItems.any((i) => i['_id'] == item['_id']);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            selectedItems.removeWhere((i) => i['_id'] == item['_id']);
                          } else {
                            selectedItems.add(item);
                          }
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.orange.shade50 : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSelected ? Colors.orange : Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 20, height: 20,
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.orange : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: isSelected ? Colors.orange : Colors.grey.shade400),
                              ),
                              child: isSelected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.w500))),
                            Text("₹${item['totalPrice']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                  // Reason
                  const Text("Reason for Return", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: returnReasons.map((r) {
                      final isSelected = reason == r['value'];
                      return InkWell(
                        onTap: () => setState(() => reason = r['value']!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.orange : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: isSelected ? Colors.orange : Colors.grey.shade300),
                          ),
                          child: Text(r['label']!, style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontSize: 12)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  // Photos
                  const Text("Add Photos", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      InkWell(
                        onTap: () async {
                          final picked = await ImagePicker().pickMultiImage();
                          if (picked.isNotEmpty) setState(() => photos.addAll(picked));
                        },
                        child: Container(
                          width: 64, height: 64,
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)),
                          child: const Icon(Icons.camera_alt, color: Colors.grey),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 64,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: photos.length,
                            itemBuilder: (context, i) => Stack(
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  width: 64, height: 64,
                                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: ImageUtils.buildImage(photos[i].path, fit: BoxFit.cover)),
                                ),
                                Positioned(
                                  top: 0, right: 8,
                                  child: GestureDetector(
                                    onTap: () => setState(() => photos.removeAt(i)),
                                    child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, size: 12, color: Colors.white)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Submit
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: submitting || selectedItems.isEmpty || reason.isEmpty
                        ? null
                        : () async {
                            setState(() => submitting = true);
                            try {
                              // Conver photos to base64 for submission
                              List<String> base64Photos = [];
                              for (var file in photos) {
                                final bytes = await file.readAsBytes();
                                base64Photos.add("data:image/jpeg;base64,${base64Encode(bytes)}");
                              }

                              final body = {
                                "orderId": widget.order['_id'],
                                "items": selectedItems.map((i) => {
                                  "itemId": i['itemId'] ?? i['_id'],
                                  "name": i['name'],
                                  "quantity": i['quantity'] ?? 1,
                                  "totalPrice": i['totalPrice']
                                }).toList(),
                                "reason": reason,
                                "reasonNote": reasonNote,
                                "photos": base64Photos,
                                "refundMethod": refundMethod,
                              };

                              final res = await Api.post('/api/returns', body);
                              if (res != null && res['success'] == true) {
                                widget.onSuccess();
                                if (context.mounted) Navigator.of(context).pop();
                              }
                            } catch (e) {
                              // Error handled
                            } finally {
                              if (mounted) setState(() => submitting = false);
                            }
                          },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: submitting 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text("Submit Return Request", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../api/api.dart';

class MobileRefundsPage extends StatefulWidget {
  static const routeName = '/account/refunds';
  const MobileRefundsPage({super.key});

  @override
  State<MobileRefundsPage> createState() => _MobileRefundsPageState();
}

class _MobileRefundsPageState extends State<MobileRefundsPage> {
  List<dynamic> refunds = [];
  bool loading = true;

  final Map<String, String> _statusLabelMap = {
    'requested': "Requested",
    'approved': "Approved",
    'rejected': "Rejected",
    'pickup_scheduled': "Pickup Scheduled",
    'picked_up': "Picked Up",
    'refunded': "Completed",
    'completed': "Completed",
  };

  @override
  void initState() {
    super.initState();
    _fetchRefunds();
  }

  Future<void> _fetchRefunds() async {
    try {
      final res = await Api.get('/api/returns');
      if (res != null) {
        final data = res['data'] ?? res;
        if (mounted) {
          setState(() {
            refunds = (data as List).toList();
            _sortRefunds();
            loading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  void _sortRefunds() {
    refunds.sort((a, b) {
      final aTime = DateTime.tryParse((a['refundedAt'] ?? a['updatedAt'] ?? a['createdAt'] ?? "").toString())?.millisecondsSinceEpoch ?? 0;
      final bTime = DateTime.tryParse((b['refundedAt'] ?? b['updatedAt'] ?? b['createdAt'] ?? "").toString())?.millisecondsSinceEpoch ?? 0;
      return bTime.compareTo(aTime);
    });
  }

  String _formatAmount(dynamic amount) {
    final value = double.tryParse(amount.toString()) ?? 0.0;
    return "₹${value % 1 == 0 ? value.toInt() : value.toStringAsFixed(2)}";
  }

  String _formatDateTime(dynamic value) {
    if (value == null) return "Date unavailable";
    try {
      final date = DateTime.parse(value.toString());
      return DateFormat('d MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return "Date unavailable";
    }
  }

  String _getOrderIdLabel(Map<String, dynamic> req) {
    final source = (req['orderId'] is Map ? req['orderId']['_id'] : req['orderId']) ?? req['_id'] ?? "";
    final clean = source.toString().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    return clean.length > 14 ? clean.substring(clean.length - 14) : (clean.isEmpty ? "NA" : clean);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F6F6),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF334155)),
              SizedBox(height: 12),
              Text("Loading your refunds...", style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE8E8E8)), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back, size: 16, color: Color(0xFF475569)),
            ),
          ),
        ),
        title: const Text("Your Refunds", style: TextStyle(color: Color(0xFF202124), fontSize: 20, fontWeight: FontWeight.bold)),
      ),
      body: refunds.isEmpty
          ? Center(
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE7E7E7))),
                child: const Text("No refunds found.", style: TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: refunds.length,
              itemBuilder: (context, index) => _RefundCard(
                refund: refunds[index],
                formatAmount: _formatAmount,
                formatDateTime: _formatDateTime,
                getOrderIdLabel: _getOrderIdLabel,
                statusLabelMap: _statusLabelMap,
              ),
            ),
    );
  }
}

class _RefundCard extends StatefulWidget {
  final Map<String, dynamic> refund;
  final String Function(dynamic) formatAmount;
  final String Function(dynamic) formatDateTime;
  final String Function(Map<String, dynamic>) getOrderIdLabel;
  final Map<String, String> statusLabelMap;

  const _RefundCard({
    required this.refund,
    required this.formatAmount,
    required this.formatDateTime,
    required this.getOrderIdLabel,
    required this.statusLabelMap,
  });

  @override
  State<_RefundCard> createState() => _RefundCardState();
}

class _RefundCardState extends State<_RefundCard> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final statusLabel = widget.statusLabelMap[widget.refund['status']] ?? "Completed";
    final initiatedAt = widget.refund['refundedAt'] ?? widget.refund['updatedAt'] ?? widget.refund['createdAt'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E7E7)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 6))],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => open = !open),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("ORDER ID", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: Color(0xFF9CA3AF))),
                          const SizedBox(height: 4),
                          Text(widget.getOrderIdLabel(widget.refund), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF222222))),
                        ],
                      ),
                      Text(widget.formatAmount(widget.refund['refundAmount'] ?? widget.refund['totalRefund'] ?? 0), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1F1F1F))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE7E7E7)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text("To: ${widget.refund['refundMethod'] == "wallet_credit" ? "Wallet" : "UPI"}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2F2F2F))),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: const Color(0xFFD9F5D9), borderRadius: BorderRadius.circular(6)),
                                  child: Text(statusLabel, style: const TextStyle(color: Color(0xFF46A046), fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF3B3B3B)),
                                children: [
                                  const TextSpan(text: "Refund initiated on "),
                                  TextSpan(text: widget.formatDateTime(initiatedAt), style: const TextStyle(fontWeight: FontWeight.normal, color: Color(0xFF6B7280))),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFECECEC))),
                        child: AnimatedRotation(
                          duration: const Duration(milliseconds: 200),
                          turns: open ? 0.25 : 0,
                          child: const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF8F8F8F)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(color: Color(0xFFFAFAFA), border: Border(top: BorderSide(color: Color(0xFFF1F1F1)))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Status: $statusLabel", style: const TextStyle(fontSize: 13, color: Color(0xFF5F6368))),
                  const SizedBox(height: 4),
                  Text("Reason: ${widget.refund['reason'] ?? "Not specified"}", style: const TextStyle(fontSize: 13, color: Color(0xFF5F6368))),
                  const SizedBox(height: 4),
                  Text("Request Id: ${widget.refund['_id']?.toString().toUpperCase().substring((widget.refund['_id']?.toString().length ?? 12).clamp(12, 100) - 12) ?? "NA"}", style: const TextStyle(fontSize: 13, color: Color(0xFF5F6368))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

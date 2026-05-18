import 'package:flutter/material.dart';

class CouponCard extends StatelessWidget {
  final dynamic coupon;

  const CouponCard({super.key, required this.coupon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(coupon['value'] ?? ""),
          Text(coupon['subtitle'] ?? ""),
        ],
      ),
    );
  }
}

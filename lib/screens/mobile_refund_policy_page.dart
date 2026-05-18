import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class MobileRefundPolicyPage extends StatelessWidget {
  static const String routeName = '/refund-policy';

  const MobileRefundPolicyPage({super.key});

  static const List<String> overviewPoints = [
    "Refunds are processed according to the timing of cancellation.",
    "Payment processing fees may not be refundable.",
    "Refunds are credited to the original payment method.",
    "Processing time for refunds varies by payment method.",
  ];

  static const List<Map<String, dynamic>> refundSections = [
    {
      "title": "Refund Processing (Razorpay)",
      "body": "All refunds are processed through Razorpay, our secure payment gateway partner.",
      "points": [
        "Refunds are processed to the original payment method used",
        "Refunds typically take 7-14 business days to reflect in your account",
        "UPI payments: Refunds appear within 5-7 business days",
        "Card payments: Refunds appear within 10-14 business days",
        "Net Banking: Refunds appear within 5-10 business days",
        "Razorpay will send you notifications about the refund status",
      ],
    },
    {
      "title": "Non-Refundable Charges",
      "body": "The following charges may not be refundable:",
      "points": [
        "Payment gateway processing fees (as per Razorpay policy)",
        "If the order has been partially prepared, preparation costs",
        "Delivery charges (if order was already out for delivery)",
        "Platform service fees (if applicable)",
      ],
    },
    {
      "title": "Refund for Cash on Delivery (COD)",
      "body": "For COD orders:",
      "points": [
        "If cancelled before acceptance, no payment is charged",
        "If cancelled after acceptance but before delivery, contact customer support",
        "If payment was already made, refunds are processed via bank transfer",
        "Bank details required for processing COD refunds",
      ],
    },
  ];

  static const List<String> returnPolicyPoints = [
    "Damaged, spoiled, or of poor quality",
    "Different from what was ordered",
    "Expired or close to expiry date",
    "Incomplete or missing items",
  ];

  static const List<String> disputePoints = [
    "Contact our customer support within 24 hours of the issue",
    "Provide order details and evidence (photos, videos, etc.)",
    "Our team will review and respond within 48-72 hours",
    "We aim to resolve disputes fairly and promptly",
    "In case of unresolved disputes, you can approach consumer courts",
  ];

  static const List<List<String>> timelineRows = [
    ["UPI", "5-7 business days"],
    ["Credit/Debit Cards", "10-14 business days"],
    ["Net Banking", "5-10 business days"],
    ["Digital Wallets", "5-7 business days"],
    ["Cash on Delivery", "10-15 business days (Bank transfer)"],
  ];

  static const List<String> termsPoints = [
    "Refunds are processed in accordance with Razorpay's policies and RBI guidelines",
    "Refund amount will be credited to the original payment method used",
    "Processing fees charged by payment gateways are non-refundable",
    "Any promotional discounts will not be refunded",
    "We reserve the right to refuse refunds in case of fraud or abuse",
    "Refunds are subject to verification of the order and customer details",
    "Business partners may have additional cancellation policies",
  ];

  @override
  Widget build(BuildContext context) {
    const String supportPhone = "+91 912 123 4449";
    const String supportEmail = "info@shopatb2b.com";

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      body: SafeArea(
        child: Column(
          children: [
            // Sticky Header
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushReplacementNamed(context, '/');
                      }
                    },
                    child: Container(
                      height: 32,
                      width: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Icon(LucideIcons.arrowLeft, size: 16, color: Color(0xFF475569)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Refund Policy",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E1E1E)),
                  ),
                ],
              ),
            ),

            // Main Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                child: Column(
                  children: [
                    // Section 1: Introduction
                    _buildSectionContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Refund Policy",
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF111111), height: 1.2),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "At B2B Info Tech, we understand that circumstances may change, and you may need to request a refund. This page outlines our refund procedures to ensure transparency and fair treatment for all customers.",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            "This policy is in compliance with Razorpay payment processing guidelines and Indian consumer protection laws.",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                        ],
                      ),
                    ),

                    // Section 2: Overview
                    _buildSectionContainer(
                      child: const SectionBlock(
                        title: "Overview",
                        points: overviewPoints,
                      ),
                    ),

                    // Section 3: Refund Sections
                    ...refundSections.map((section) => _buildSectionContainer(
                      child: SectionBlock(
                        title: section['title']!,
                        body: section['body'],
                        points: List<String>.from(section['points']),
                      ),
                    )),

                    // Section 4: Return Policy
                    _buildSectionContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Return Policy",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "If you receive items that are:",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                          const BulletList(items: returnPolicyPoints),
                          const SizedBox(height: 16),
                          const Text(
                            "You may request a return and full refund within 24 hours of delivery. Please contact customer support immediately with photos as evidence.",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                        ],
                      ),
                    ),

                    // Section 5: Dispute Resolution
                    _buildSectionContainer(
                      child: const SectionBlock(
                        title: "Dispute Resolution",
                        body: "In case of any dispute regarding refunds:",
                        points: disputePoints,
                      ),
                    ),

                    // Section 6: Refund Timeline
                    _buildSectionContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Refund Timeline",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAFAFA),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFEFEFEF)),
                            ),
                            child: Column(
                              children: timelineRows.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final method = entry.value[0];
                                final time = entry.value[1];
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    border: idx != timelineRows.length - 1 ? const Border(bottom: BorderSide(color: Color(0xFFECECEC))) : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(method, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F))),
                                      Flexible(
                                        child: Text(time, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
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

                    // Section 7: Important Terms
                    _buildSectionContainer(
                      child: const SectionBlock(
                        title: "Important Terms & Conditions",
                        points: termsPoints,
                      ),
                    ),

                    // Section 8: Need Help?
                    _buildSectionContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Need Help?",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "If you have questions about our Refund Policy, please contact us:",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAFAFA),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFEFEFEF)),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text("Email: ", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111111))),
                                    Text(supportEmail, style: TextStyle(fontSize: 14, color: Color(0xFF2F2F2F))),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text("Phone: ", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111111))),
                                    Text(supportPhone, style: TextStyle(fontSize: 14, color: Color(0xFF2F2F2F))),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text("Business Hours: ", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111111))),
                                    Expanded(child: Text("Monday - Saturday, 9:00 AM - 6:00 PM", style: TextStyle(fontSize: 14, color: Color(0xFF2F2F2F)))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "We are committed to providing fair and transparent refund policies in compliance with Indian consumer protection laws and Razorpay guidelines.",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                        ],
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

  Widget _buildSectionContainer({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.06),
            blurRadius: 30,
            offset: Offset(0, 8),
          )
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class BulletList extends StatelessWidget {
  final List<String> items;
  const BulletList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 11, right: 12),
                height: 6,
                width: 6,
                decoration: const BoxDecoration(
                  color: Color(0xFF1E1E1E),
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Text(
                  item,
                  style: const TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

class SectionBlock extends StatelessWidget {
  final String title;
  final String? body;
  final List<String>? points;
  const SectionBlock({super.key, required this.title, this.body, this.points});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
        ),
        if (body != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              body!,
              style: const TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
            ),
          ),
        if (points != null && points!.isNotEmpty)
          BulletList(items: points!),
      ],
    );
  }
}

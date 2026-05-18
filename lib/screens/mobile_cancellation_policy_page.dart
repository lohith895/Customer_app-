import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

// -- Static Data --
const List<String> overviewPoints = [
  "You may cancel your order before the business begins preparation",
  "Refunds are processed according to the timing of cancellation",
  "Payment processing fees may not be refundable",
  "Refunds are credited to the original payment method",
  "Processing time for refunds varies by payment method",
];

const List<Map<String, dynamic>> cancellationSections = [
  {
    "title": "Before Order Preparation Begins",
    "body": "You can cancel your order without any penalty if the cancellation is made before the business starts preparing your items.",
    "points": [
      "Full refund will be processed to your original payment method",
      "No cancellation charges apply",
      "Refund typically processed within 7-14 business days",
      "You will receive an email confirmation of cancellation",
    ],
  },
  {
    "title": "After Order Preparation Begins",
    "body": "If the business has already started preparing your order, cancellation policies may vary:",
    "points": [
      "Partial refund may be applicable based on business policy",
      "Cancellation charges may apply",
      "Approval required from the business partner",
      "Contact customer support for assistance",
    ],
  },
  {
    "title": "After Order Is Out for Delivery",
    "body": "Once the order is out for delivery:",
    "points": [
      "Cancellation may not be possible",
      "Contact customer support immediately for any issues",
      "Refunds only available if there's an issue with the order",
      "Return policy applies if order is delivered",
    ],
  },
];

const List<String> accountRequestSteps = [
  "Log in to your account",
  'Go to "My Orders" section',
  "Select the order you want to cancel",
  'Click on "Cancel Order" button',
  "Follow the prompts to confirm cancellation",
  "You'll receive a confirmation email",
];

List<String> supportRequestPoints(String supportPhone, String supportEmail) => [
  "Call our customer support at: $supportPhone",
  "Email us at: $supportEmail",
  "Provide your order number and reason for cancellation",
  "Our support team will assist you promptly",
];

// -- Components --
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

// -- Main Page --
class MobileCancellationPolicyPage extends StatelessWidget {
  static const String routeName = '/cancellation-policy';
  const MobileCancellationPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Note: In React code, this comes from SubdomainContext.
    // Placeholders are used here as the context is not yet implemented in Flutter.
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
                    "Cancellation Policy",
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
                            "Cancellation Policy",
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF111111), height: 1.2),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "At B2B Info Tech, we understand that circumstances may change, and you may need to cancel your order. This page outlines our cancellation procedures to ensure transparency and fair treatment for all customers.",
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

                    // Section 3: Cancellation Policy Details
                    _buildSectionContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Cancellation Policy",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const SizedBox(height: 16),
                          ...cancellationSections.map((section) => Padding(
                            padding: const EdgeInsets.only(bottom: 24),
                            child: SectionBlock(
                              title: section["title"]!,
                              body: section["body"],
                              points: List<String>.from(section["points"]),
                            ),
                          )),
                        ],
                      ),
                    ),

                    // Section 4: How to Request Cancellation
                    _buildSectionContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "How to Request Cancellation",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Option 1: Through Your Account",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const BulletList(items: accountRequestSteps),
                          const SizedBox(height: 24),
                          const Text(
                            "Option 2: Contact Customer Support",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "If you cannot cancel through your account or need assistance:",
                            style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
                          ),
                          BulletList(items: supportRequestPoints(supportPhone, supportEmail)),
                        ],
                      ),
                    ),

                    // Section 5: Need Help?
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
                            "If you have questions about our Cancellation Policy, please contact us:",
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
                            "We are committed to providing fair and transparent cancellation policies in compliance with Indian consumer protection laws and Razorpay guidelines.",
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

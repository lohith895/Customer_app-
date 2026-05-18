import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class MobilePrivacyPolicyPage extends StatelessWidget {
  static const String routeName = '/privacy-policy';

  const MobilePrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Note: In React code, this comes from SubdomainContext.
    // Placeholders are used here as the context is not yet implemented in Flutter.
    const String supportPhone = "+91 912 123 4449";
    const String supportEmail = "info@shopatb2b.com";
    const String supportAddress = "Vijayawada, Andhra Pradesh";

    return Scaffold(
      backgroundColor: Colors.white,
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
                    "Privacy Policy",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E1E1E)),
                  ),
                ],
              ),
            ),

            // Main Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Privacy Policy",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF111111), height: 1.2),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Last updated: October 28, 2025",
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 24),
                    
                    _buildSectionText(
                      "ShopAtB2B (\"we\", \"us\", \"our\") values your privacy and is committed to protecting your personal information. By using our platform (ShopAtB2B website and associated services), you consent to the collection and use of your information as described in this Policy. This Privacy Policy applies to both customer and business users of our services.",
                    ),
                    
                    const SizedBox(height: 24),
                    _buildHeading("Information We Collect"),
                    _buildSectionText(
                      "We collect information you provide directly and some automatically.",
                    ),
                    
                    const SizedBox(height: 16),
                    _buildSubHeading("For Customers"),
                    _buildSectionText("This typically includes:"),
                    _buildBulletList([
                      "Your full name, email address, and phone number",
                      "Delivery/shipping address",
                      "Payment information (e.g. credit/debit card or bank details) needed to process orders",
                      "Basic account credentials (username/password)",
                      "Device or app usage data (like IP address, browser type) for security and analytics",
                    ]),
                    
                    const SizedBox(height: 16),
                    _buildSubHeading("For Business Accounts"),
                    _buildSectionText(
                      "We additionally require official business details for verification – such as:",
                    ),
                    _buildBulletList([
                      "Your business/legal name",
                      "Company registration number",
                      "Permanent Account Number (PAN)",
                      "GSTIN or other tax ID",
                      "Trade license details",
                      "Any other government-issued licenses",
                    ]),
                    const SizedBox(height: 8),
                    const Text(
                      "These fields mirror industry practices.",
                      style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("How We Use Your Information"),
                    _buildSectionText(
                      "We use personal data to operate the service and improve your experience. This includes:",
                    ),
                    _buildBulletList([
                      "Processing and fulfilling your orders",
                      "Communicating order status",
                      "Sending invoices and support messages",
                      "Providing customer service",
                      "Sending service notifications (e.g. confirmations) and, with your consent, marketing or promotional offers",
                    ]),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "As one e-commerce policy explains, personal information is used \"to enable the provision of services opted by you; to communicate necessary account and product/service related information; to allow you to receive quality customer care; to undertake necessary fraud and money laundering prevention checks; and to comply with applicable laws.\"",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "In short, we collect only what is needed to provide and secure our services. Payment details are used only to complete transactions – we do not use them for any other purpose.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Payment Processing"),
                    _buildSectionText(
                      "We partner with Razorpay (a PCI-compliant payment gateway) to process payments. As noted in similar terms, \"We accept payments via Razorpay, a PCI-compliant gateway.\" Your payment card or bank details are securely transmitted to Razorpay and are not stored by us.",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "You agree that all charges for your orders will be processed through Razorpay; if payment authorization fails, we may cancel the order. Razorpay's own privacy policy governs their handling of payment data.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Sharing of Information"),
                    _buildSectionText(
                      "We do not sell or rent your personal data. We only share information with third parties as necessary to operate the service or comply with law. For example:",
                    ),
                    _buildBulletList([
                      "We may share your delivery address with courier services to fulfill transactions",
                      "We may share your payment details with Razorpay solely to fulfill transactions",
                      "We may disclose information to comply with legal obligations (e.g. tax authorities or law enforcement) or to protect our rights",
                    ]),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "We will not otherwise disclose personal data without your consent.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Pharmacy Orders"),
                    _buildSectionText(
                      "If a customer places an order that requires a prescription:",
                    ),
                    _buildBulletList([
                      "We may collect uploaded prescription documents.",
                      "These prescriptions are shared only with the licensed pharmacy responsible for fulfilling the order.",
                      "We do not use prescription data for marketing or analytics.",
                      "We do not store prescription information longer than required for order verification, regulatory compliance, or dispute resolution.",
                      "ShopAtB2B does not provide medical advice or evaluate prescriptions. Verification is handled solely by the licensed pharmacy.",
                    ]),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Cookies and Tracking"),
                    _buildSectionText(
                      "We use cookies, web beacons, and similar technologies to enhance and analyze the user experience. These may include session cookies, authentication tokens, and analytics pixels. You can usually control or disable cookies via your browser settings, but this may limit some site functionality.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Your Rights"),
                    _buildSectionText(
                      "You may update or delete your account information by contacting us. You can also opt out of promotional communications at any time. We will retain your data only as long as needed to provide services or as required by law (e.g. accounting records).",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Policy Updates"),
                    _buildSectionText(
                      "We may update this Privacy Policy from time to time. The \"Last Updated\" date will indicate the current version. Significant changes will be posted on our site. Your continued use of ShopAtB2B after updates means you accept the revised policy.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Contact Us"),
                    _buildSectionText(
                      "If you have any questions about this Privacy Policy or our privacy practices, please contact us:",
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFEFEFEF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildContactRow("Email", supportEmail),
                          const SizedBox(height: 8),
                          _buildContactRow("Phone", supportPhone),
                          const SizedBox(height: 8),
                          _buildContactRow("Address", supportAddress),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 32),
                    const Divider(color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 16),
                    const Text(
                      "This Privacy Policy is effective as of the date above and will remain in effect except with respect to any changes in its provisions in the future.",
                      style: TextStyle(fontSize: 13, height: 1.6, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
      ),
    );
  }

  Widget _buildSubHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
      ),
    );
  }

  Widget _buildSectionText(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF2F2F2F)),
    );
  }

  Widget _buildBulletList(List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, right: 12),
                height: 5,
                width: 5,
                decoration: const BoxDecoration(color: Color(0xFF475569), shape: BoxShape.circle),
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

  Widget _buildContactRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("$label: ", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111111))),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 14, color: Color(0xFF2F2F2F)))),
      ],
    );
  }
}

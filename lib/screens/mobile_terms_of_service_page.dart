import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class MobileTermsOfServicePage extends StatelessWidget {
  static const String routeName = '/terms-of-service';

  const MobileTermsOfServicePage({super.key});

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
                    "Terms & Conditions",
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
                      "Terms & Conditions",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF111111), height: 1.2),
                    ),
                    const SizedBox(height: 24),
                    
                    _buildSectionText(
                      "These Terms of Service govern your use of the ShopAtB2B platform and its features (including AboutB2B and Features pages). By accessing or using our website or services (e.g. placing orders, creating an account), you agree to these Terms. If you do not agree, please do not use our services. As industry terms state, simply using the platform constitutes acceptance of the Terms.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("User Accounts"),
                    _buildSectionText(
                      "Both customers and businesses must register for an account to use ShopAtB2B. You agree to provide complete and accurate information (name, contact info, etc.).",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "Businesses must ensure that they are authorized to act on behalf of the company, and must submit valid business identification (company name, PAN/GSTIN, licenses) for verification. You are responsible for maintaining the confidentiality of your account credentials and for all activity under your account. You agree not to impersonate others or create multiple accounts unlawfully.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Marketplace Function"),
                    _buildSectionText(
                      "ShopAtB2B is an online marketplace that facilitates transactions between customers and businesses. We do not take ownership of or physically handle the products sold by businesses. All orders and sales are contracts directly between you (the customer) and the business merchant. We are merely a facilitator of these transactions.",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "We \"function solely as an online marketplace… enabling transactions between Users and Sellers… [and] at no point do[es the company] take possession of any Products… nor hold any rights, title or interest in those Products.\"",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Pharmacy Related Products"),
                    _buildSectionText(
                      "ShopAtB2B is not an online pharmacy and does not independently sell medicines. Only licensed pharmacies may list and sell pharmaceutical products. Prescription-only medicines require a valid prescription, which must be uploaded by the buyer and verified by the licensed pharmacy before the order is fulfilled. Pharmacies are solely responsible for:",
                    ),
                    _buildOrderedList([
                      "Verifying prescriptions",
                      "Ensuring product authenticity",
                      "Complying with legal regulations",
                      "Maintaining storage and handling requirements",
                    ]),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "As such, we are not liable for any issues arising from product quality, availability, or delivery delays – those are responsibilities of the selling business.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Payments"),
                    _buildSectionText(
                      "All prices are in INR (Indian Rupees) and are payable online. You agree to pay all fees charged for your purchases, including applicable taxes. Payments are processed via Razorpay. Your payment is not complete until Razorpay authorizes it. In case of payment failure (e.g. declined card), we may cancel your order. Refunds (if any) will be handled according to our refund policy.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Content and Conduct"),
                    _buildSectionText(
                      "You agree not to misuse the platform. Prohibited behavior includes:",
                    ),
                    _buildBulletList([
                      "Unlawful activities",
                      "Infringing intellectual property rights",
                      "Uploading malicious content",
                      "Harassing others",
                      "Reselling our services",
                      "Manipulating the site or using it to violate any laws",
                    ]),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Intellectual Property"),
                    _buildSectionText(
                      "All content on ShopAtB2B (text, graphics, logos, software, etc.) is our property or licensed to us, and is protected by copyright and other laws. You may view and use content only for personal, non-commercial purposes related to our service.",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "\"All content on this website… is owned by [the company] or its licensors. You may view content for personal, non-commercial use only.\"",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "You may not copy, distribute, or create derivative works from our content without permission.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Limitation of Liability"),
                    _buildSectionText(
                      "TO THE MAXIMUM EXTENT PERMITTED BY LAW, SHOPATB2B AND ITS AFFILIATES WILL NOT BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, OR CONSEQUENTIAL DAMAGES ARISING FROM YOUR USE OF THE SERVICE.",
                    ),
                    const SizedBox(height: 16),
                    _buildSectionText(
                      "This includes issues like lost profits or data. Our total liability in connection with any order or dispute will not exceed the amount you paid for the specific service. We provide the platform \"as is\" and do not guarantee uninterrupted or error-free operation.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Indemnification"),
                    _buildSectionText(
                      "You agree to defend, indemnify, and hold harmless ShopAtB2B (and its officers, directors, employees) from any claims, liabilities, or expenses arising from your breach of these Terms or misuse of the service.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Modifications"),
                    _buildSectionText(
                      "We may update these Terms from time to time. We will post the latest version on our site with a \"Last Updated\" date. It's your responsibility to review these Terms periodically. Continued use after updates signifies your acceptance.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Governing Law"),
                    _buildSectionText(
                      "These Terms are governed by the laws of the jurisdiction in which our company is incorporated. Any legal dispute shall be resolved in the appropriate courts of that jurisdiction.",
                    ),
                    
                    const SizedBox(height: 32),
                    _buildHeading("Contact"),
                    _buildSectionText(
                      "For questions about our policies or your data, please contact us:",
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
                      "These Terms of Service are effective as of the date above and will remain in effect except with respect to any changes in its provisions in the future.",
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

  Widget _buildOrderedList(List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final item = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    "$index.",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF111111)),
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
          );
        }).toList(),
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

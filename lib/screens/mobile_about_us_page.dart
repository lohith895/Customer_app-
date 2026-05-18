import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../utils/app_assets.dart';
import '../utils/image_utils.dart';
import 'mobile_features/mobile_features_page.dart';

class MobileAboutUsPage extends StatefulWidget {
  static const String routeName = '/about-us';

  const MobileAboutUsPage({super.key});

  @override
  State<MobileAboutUsPage> createState() => _MobileAboutUsPageState();
}

class _MobileAboutUsPageState extends State<MobileAboutUsPage> with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  final List<Map<String, dynamic>> _businessTypes = [
    {"name": "Supermarket", "image": AppAssets.superm, "accent": const Color(0xFFE8F1FF)},
    {"name": "Restaurant", "image": AppAssets.restaurant, "accent": const Color(0xFFEEF7EC)},
    {"name": "Coffee Shop", "image": AppAssets.coffee, "accent": const Color(0xFFFFF2E8)},
    {"name": "Medical Store", "image": AppAssets.med, "accent": const Color(0xFFEDF6FF)},
    {"name": "Cloud kitchen", "image": AppAssets.cloudKitchen, "accent": const Color(0xFFEEF8EF)},
    {"name": "Textile", "image": AppAssets.textile, "accent": const Color(0xFFF7EDFF)},
    {"name": "Play arena", "image": AppAssets.playArena, "accent": const Color(0xFFFFF0EF)},
    {"name": "Mess", "image": AppAssets.mess, "accent": const Color(0xFFEEF8EF)},
    {"name": "Footwear Shop", "image": AppAssets.footwear, "accent": const Color(0xFFFFF0F6)},
    {"name": "Home Appliances", "image": AppAssets.homeAppliances, "accent": const Color(0xFFFFF8E7)},
    {"name": "Wholesale Business", "image": AppAssets.wholesale, "accent": const Color(0xFFEEF0FF)},
    {"name": "Fruits and Vegetables", "image": AppAssets.vegetables, "accent": const Color(0xFFEEF8EF)},
  ];

  final List<String> _missionPoints = [
    "Seamless e-commerce integration",
    "Customized website development",
    "Reliable technical support",
    "Secure and scalable digital infrastructure",
  ];

  final List<String> _businessOwnerPoints = [
    "Easy-to-use platform to list products or services",
    "Manage orders and customer interactions efficiently",
    "Access to analytics and sales reports",
    "Custom website options tailored to your brand",
  ];

  final List<String> _customerPoints = [
    "Browse a wide variety of local products and services",
    "Seamless ordering",
    "Secure and easy checkout",
    "Support small businesses directly in your community",
  ];

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    
    _bounceAnimation = Tween<double>(begin: 0, end: 10).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      body: Column(
        children: [
          // Sticky Header
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              border: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Icon(LucideIcons.arrowLeft, size: 16, color: Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "About Us",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              child: Column(
                children: [
                  // Logo Section
                  _buildSectionCard(
                    padding: const EdgeInsets.all(16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: ImageUtils.buildImage(
                        AppAssets.logo,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Main About Us Text
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "About Us",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111111),
                          ),
                        ),
                        const SizedBox(height: 16),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.8,
                              color: Color(0xFF2F2F2F),
                            ),
                            children: [
                              TextSpan(
                                text: "Ai1 Shopping",
                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF111111)),
                              ),
                              TextSpan(
                                text: " is a platform built for small businesses to post and sell their menu items online. Retail stores, service providers, and farmers can showcase their offerings, allowing customers to browse, add to cart, and order directly either for pickup or delivery.",
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildDescriptionText(
                          "For instance, a farmer can post their produce and reach customers directly, cutting out middlemen and increasing profits. Similarly, electricians can list their services, and customers can reach out without friction.",
                        ),
                        const SizedBox(height: 20),
                        _buildDescriptionText(
                          "Our platform also provides an end-to-end solution for retail stores handling orders, billing, accounting, inventory, customer and employee management, analytics, and more all in one affordable system.",
                        ),
                        const SizedBox(height: 20),
                        _buildDescriptionText(
                          "Even wholesalers, distributors, and manufacturers can benefit from our mobile-friendly platform and custom websites tailored to their business needs.",
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Our Mission
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Our Mission",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111111),
                          ),
                        ),
                        const SizedBox(height: 12),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.8,
                              color: Color(0xFF2F2F2F),
                            ),
                            children: [
                              TextSpan(text: "Our mission is to "),
                              TextSpan(
                                text: "simplify digital transformation",
                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF111111)),
                              ),
                              TextSpan(text: " for vendors through intuitive tools and robust platforms."),
                            ],
                          ),
                        ),
                        _BulletList(items: _missionPoints),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Business Types Grid
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Business Types We Support",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111111),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.9,
                          ),
                          itemCount: _businessTypes.length,
                          itemBuilder: (context, index) {
                            final type = _businessTypes[index];
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: type['accent'],
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFEFEFEF)),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ImageUtils.buildImage(
                                    type['image'],
                                    height: 64,
                                    width: 64,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    type['name'],
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF1F1F1F),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Business Owners
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Business Owners",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111111),
                          ),
                        ),
                        _BulletList(items: _businessOwnerPoints),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Customers
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Customers",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111111),
                          ),
                        ),
                        _BulletList(items: _customerPoints),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Know More Section
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(context, MobileFeaturesPage.routeName),
                      child: Column(
                        children: [
                          AnimatedBuilder(
                            animation: _bounceAnimation,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: Offset(0, _bounceAnimation.value),
                                child: child,
                              );
                            },
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x3D000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(LucideIcons.arrowDown, color: Colors.white, size: 24),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "Know More",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEFEFEF)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.06),
            blurRadius: 30,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildDescriptionText(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        height: 1.8,
        color: Color(0xFF2F2F2F),
      ),
    );
  }
}

class _BulletList extends StatelessWidget {
  final List<String> items;
  const _BulletList({required this.items});

  @override
  Widget build(BuildContext context) {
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
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.8,
                    color: Color(0xFF2F2F2F),
                  ),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

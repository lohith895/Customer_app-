import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class _FeatureSummary {
  final String name;
  final String imageAsset;

  const _FeatureSummary({
    required this.name,
    required this.imageAsset,
  });
}

class _FeatureDetail {
  final String title;
  final String description;
  final String imageAsset;

  const _FeatureDetail({
    required this.title,
    required this.description,
    required this.imageAsset,
  });
}

const List<_FeatureSummary> _teamMembers = [
  _FeatureSummary(name: 'Website', imageAsset: 'uploads/website.png'),
  _FeatureSummary(name: 'Add Location', imageAsset: 'uploads/location.jpg'),
  _FeatureSummary(name: 'Search products', imageAsset: 'uploads/searchp.png'),
  _FeatureSummary(name: 'Order products', imageAsset: 'uploads/order.webp'),
  _FeatureSummary(name: 'Track your order', imageAsset: 'uploads/track.webp'),
  _FeatureSummary(name: 'View Order History', imageAsset: 'uploads/history.png'),
  _FeatureSummary(name: 'Khata Book*', imageAsset: 'uploads/kathabook.png'),
  _FeatureSummary(name: 'Pay Online*', imageAsset: 'uploads/pay.avif'),
  _FeatureSummary(name: 'Reviews and Feedback*', imageAsset: 'uploads/review.jpeg'),
  _FeatureSummary(name: 'Cancel and Easy Returns*', imageAsset: 'uploads/cancel.webp'),
  _FeatureSummary(name: 'Doorstep Delivery*', imageAsset: 'uploads/delivery.avif'),
  _FeatureSummary(name: 'Support', imageAsset: 'uploads/support.webp'),
];

const List<_FeatureDetail> _features = [
  _FeatureDetail(
    title: 'Multi-store application',
    description:
        'This platform allows customers to access multiple stores or sellers '
        'through a single experience, offering a wide range of products and '
        'services in one place. It makes shopping easier by letting users '
        'browse, compare, and purchase items from different vendors without '
        'switching apps. Customers benefit from a unified cart, secure '
        'checkout, and order tracking across stores. Filters and search make '
        'it easy to find specific products, while ratings and reviews help '
        'customers make informed choices.',
    imageAsset: 'uploads/website.png',
  ),
  _FeatureDetail(
    title: 'Location',
    description:
        "The 'Save Your Default Location' feature helps customers store their "
        'preferred delivery address for faster checkout. Once saved, the app '
        'can preselect that address automatically, reducing repeated data '
        'entry. Customers can still order to other locations whenever needed, '
        'whether for family, friends, or work. This gives users the '
        'convenience of a default address without losing flexibility.',
    imageAsset: 'uploads/location.jpg',
  ),
  _FeatureDetail(
    title: 'Search Products',
    description:
        'Customers can search products quickly and find what they need by '
        'typing keywords into the search bar. Relevant results appear fast, '
        'which saves time and effort. Filters for category, price, rating, '
        'and availability make it easier to narrow down choices. Smart '
        'suggestions and autocomplete also guide users toward popular or '
        'matching items.',
    imageAsset: 'uploads/searchp.png',
  ),
  _FeatureDetail(
    title: 'Order Online',
    description:
        'Customers can order online from the comfort of home using the web '
        'app. With just a few taps, they can browse available products or '
        'services, add items to the cart, and complete the purchase securely. '
        'This removes the need to visit physical stores and helps users shop '
        'more efficiently. Real-time updates, including order confirmation '
        'and dispatch status, keep the process transparent.',
    imageAsset: 'uploads/order.webp',
  ),
  _FeatureDetail(
    title: 'Track Your Orders',
    description:
        'Customers can monitor the status of an order in real time from the '
        'moment it is placed until it is ready. Updates such as confirmation, '
        'processing, and readiness for pickup help reduce uncertainty and let '
        'users plan their collection time more easily. This feature is '
        'especially useful for pickup-based ordering where visibility matters.',
    imageAsset: 'uploads/track.webp',
  ),
  _FeatureDetail(
    title: 'History',
    description:
        "The 'Order History' feature gives customers a detailed record of "
        'their past purchases, including products, stores, order dates, and '
        'more. It makes it easy to reorder favorites without searching again. '
        'It also helps with returns, complaints, or simple spending review. '
        'A clear history improves convenience and gives customers better '
        'control over their shopping activity.',
    imageAsset: 'uploads/history.png',
  ),
  _FeatureDetail(
    title: 'Khata Book*',
    description:
        "The 'Khata Page' feature allows customers to buy or borrow products "
        'on credit, with due amounts recorded securely in the app. Each '
        'transaction is logged with product details, quantity, date, and '
        'total due, so both the customer and the store have clear records. '
        'Users can review outstanding balances at any time and pay later '
        'through the app or in person. This is especially useful for trusted, '
        'repeat customers in local-store relationships.',
    imageAsset: 'uploads/kathabook.png',
  ),
  _FeatureDetail(
    title: 'Pay Online*',
    description:
        "The 'Pay Online' feature allows customers to complete purchases "
        'securely through digital payment methods such as UPI, cards, net '
        'banking, and wallets. It removes the need for cash handling and '
        'makes checkout faster. Customers receive instant confirmation and '
        'digital receipts, while secure gateways help protect transactions. '
        'The result is a smoother and more reliable payment experience.',
    imageAsset: 'uploads/pay.avif',
  ),
  _FeatureDetail(
    title: 'Reviews and Feedback*',
    description:
        "The 'Reviews and Feedback' feature lets customers share product and "
        'store experiences after a purchase. Ratings and written feedback help '
        'other users make informed decisions and encourage store owners to '
        'maintain high service quality. Positive reviews build trust, while '
        'constructive feedback helps vendors improve their offerings over '
        'time.',
    imageAsset: 'uploads/review.jpeg',
  ),
  _FeatureDetail(
    title: 'Cancel and Easy Returns*',
    description:
        "The 'Cancel and Easy Returns' feature gives customers flexibility "
        'and peace of mind. Orders can be canceled before processing when '
        'plans change, and return requests can be submitted for defective or '
        'unexpected items. The process is designed to stay simple, with clear '
        'steps and prompt refunds or replacements after verification. This '
        'helps build trust and reduces hesitation while shopping.',
    imageAsset: 'uploads/cancel.webp',
  ),
  _FeatureDetail(
    title: 'Doorstep Delivery*',
    description:
        "The 'Doorstep Delivery' feature brings orders directly to the "
        "customer's preferred address. It saves travel time and adds "
        'convenience for busy users, elderly customers, and anyone with '
        'limited mobility. Real-time updates and delivery tracking improve '
        'transparency, while reliable fulfillment supports a better overall '
        'shopping experience.',
    imageAsset: 'uploads/delivery.avif',
  ),
  _FeatureDetail(
    title: 'Support',
    description:
        "The 'Support' feature gives customers timely help whenever they have "
        'questions or face issues. It can include live chat, email support, '
        'or helpline options so users can reach assistance easily. Whether '
        'the issue is about order status, payments, returns, or app '
        'navigation, responsive support improves trust and helps keep the '
        'shopping experience stress free.',
    imageAsset: 'uploads/support.webp',
  ),
];

const List<String> _benefits = [
  'View available products',
  'View in Telugu',
  'Track your orders',
  'Best user experience',
  'Make order reservations',
  'No waiting at stores',
  'Multi-store application',
  'Order online',
];

class MobileFeaturesPage extends StatelessWidget {
  static const String routeName = '/features';

  const MobileFeaturesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(onBack: () => _handleBack(context)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _HeroCard(),
                        const SizedBox(height: 12),
                        _FeatureGridCard(items: _teamMembers),
                        const SizedBox(height: 12),
                        const _SectionHeaderCard(title: 'More About Our Features'),
                        const SizedBox(height: 12),
                        for (final feature in _features) ...[
                          _FeatureDetailCard(feature: feature),
                          const SizedBox(height: 12),
                        ],
                        const _BenefitsCard(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushReplacementNamed('/');
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;

  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFFFDFDFD),
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(999),
              child: Ink(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 16,
                  color: Color(0xFF475569),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Features',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111827),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          _FeatureImage(
            assetPath: 'uploads/aboutus.png',
            height: 176,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            fit: BoxFit.cover,
          ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Key features',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: Color(0xFF111111),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '* features are upcoming ones',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureGridCard extends StatelessWidget {
  final List<_FeatureSummary> items;

  const _FeatureGridCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEFEFEF)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _FeatureImage(
                  assetPath: item.imageAsset,
                  height: 56,
                  width: 56,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeaderCard extends StatelessWidget {
  final String title;

  const _SectionHeaderCard({required this.title});

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF111111),
        ),
      ),
    );
  }
}

class _FeatureDetailCard extends StatelessWidget {
  final _FeatureDetail feature;

  const _FeatureDetailCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FeatureImage(
            assetPath: feature.imageAsset,
            height: 176,
            width: double.infinity,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.circular(18),
          ),
          const SizedBox(height: 16),
          Text(
            feature.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: Color(0xFF111111),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            feature.description,
            style: const TextStyle(
              fontSize: 15,
              height: 1.8,
              color: Color(0xFF2F2F2F),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard();

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Benefits of Using This Platform',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111111),
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _benefits.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemBuilder: (context, index) {
              return Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  _benefits[index],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: Color(0xFF475569),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CardSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _CardSurface({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 30,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _FeatureImage extends StatelessWidget {
  final String assetPath;
  final double? height;
  final double? width;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const _FeatureImage({
    required this.assetPath,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: borderRadius,
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: Color(0xFF94A3B8),
        size: 28,
      ),
    );

    final image = ImageUtils.buildImage(
      assetPath,
      height: height,
      width: width,
      fit: fit,
      errorWidget: placeholder,
    );

    if (borderRadius == null) {
      return image;
    }

    return ClipRRect(
      borderRadius: borderRadius!,
      child: image,
    );
  }
}

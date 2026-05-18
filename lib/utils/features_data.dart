import '../models/feature_detail_item.dart';
import '../models/feature_overview_item.dart';
import 'app_assets.dart';

const List<FeatureOverviewItem> teamMembers = [
  FeatureOverviewItem(name: 'Website', assetPath: AppAssets.website),
  FeatureOverviewItem(name: 'Add Location', assetPath: AppAssets.location),
  FeatureOverviewItem(name: 'Search products', assetPath: AppAssets.search),
  FeatureOverviewItem(name: 'Order products', assetPath: AppAssets.order),
  FeatureOverviewItem(name: 'Track your order', assetPath: AppAssets.track),
  FeatureOverviewItem(name: 'View Order History', assetPath: AppAssets.history),
  FeatureOverviewItem(name: 'Khata Book*', assetPath: AppAssets.book),
  FeatureOverviewItem(name: 'Pay Online*', assetPath: AppAssets.pay),
  FeatureOverviewItem(
    name: 'Reviews & Feedbacks*',
    assetPath: AppAssets.review,
  ),
  FeatureOverviewItem(
    name: 'Cancel & easy returns*',
    assetPath: AppAssets.cancel,
  ),
  FeatureOverviewItem(
    name: 'Door step Delivery*',
    assetPath: AppAssets.delivery,
  ),
  FeatureOverviewItem(name: 'Support', assetPath: AppAssets.support),
];

const List<FeatureDetailItem> features = [
  FeatureDetailItem(
    title: 'Multi store application',
    description:
        'This platform allows customers to access multiple stores or sellers '
        'through a single platform, offering a wide range of products and '
        'services in one place. It enhances convenience by enabling users to '
        'browse, compare, and purchase items from different vendors without '
        'switching apps. Customers benefit from a unified cart, secure '
        'checkout, and order tracking across all stores. Filters and search '
        'options make it easy to find specific products. Additionally, users '
        'can view store ratings and reviews, ensuring informed decisions. '
        'Overall, the multi-store feature provides a seamless, time-saving '
        'shopping experience with diverse choices and centralized management '
        'of orders.',
    assetPath: AppAssets.website,
  ),
  FeatureDetailItem(
    title: 'Location',
    description:
        "The 'Save Your Default Location' feature allows customers to quickly "
        'set and save their preferred delivery address, making future '
        'checkouts faster and more convenient. Once set, the app '
        'automatically selects the default location for deliveries, reducing '
        'the need to re-enter address details each time. Additionally, users '
        'have the flexibility to order for other locations as needed - '
        "whether it's for friends, family, or work - by simply selecting or "
        'entering a new address during checkout. This dual convenience '
        'ensures a smooth and efficient ordering process, catering to both '
        'regular personal use and one-time orders for other locations',
    assetPath: AppAssets.location,
  ),
  FeatureDetailItem(
    title: 'Search Products',
    description:
        'You can Search Products quickly and find exactly what they need by '
        'typing keywords into the search bar. It streamlines the shopping '
        'experience by displaying relevant results instantly, saving time and '
        'effort. Users can filter search results by category, price, rating, '
        'or availability, making it easier to narrow down choices. This '
        'feature also includes smart suggestions and autocomplete to guide '
        'users toward popular or matching items. Whether browsing broadly or '
        'looking for something specific, the product search feature enhances '
        'convenience and ensures you discover and access their desired '
        'products with ease and accuracy.',
    assetPath: AppAssets.search,
  ),
  FeatureDetailItem(
    title: 'Order online',
    description:
        'you can Order Online from the comfort of your home using the our web '
        'app With just a few clicks, you can browse available products or '
        'services, add items to their cart, and complete the purchase '
        'securely. This feature eliminates the need to visit physical stores, '
        'saving time and effort. Customers also receive real-time order '
        'updates, including confirmation, dispatch. The seamless online '
        'ordering experience ensures convenience, accessibility, and speed, '
        'making shopping more user-friendly and efficient, especially for '
        'those with busy lifestyles or limited mobility.',
    assetPath: AppAssets.order,
  ),
  FeatureDetailItem(
    title: 'Track your orders',
    description:
        'You can Track Order to monitor the status of their order in '
        'real-time from the moment it is placed until it is prepared and '
        'ready for pickup. Customers receive updates such as order '
        'confirmation, processing, and readiness for collection. This feature '
        'ensures transparency and keeps users informed, reducing uncertainty '
        'and wait-time anxiety. Ideal for pickup-based or store-collection '
        'models, it allows users to plan accordingly and collect their order '
        'at the right time. It enhances the overall user experience by '
        'offering visibility and control without the need for delivery '
        'logistics.',
    assetPath: AppAssets.track,
  ),
  FeatureDetailItem(
    title: 'History',
    description:
        "The 'Order History' feature provides customers with a detailed "
        'record of all their past purchases within the app. Users can view '
        'previous orders, including product details, store names, order '
        'dates. This helps in quickly reordering favorite items without '
        'having to search again. It also serves as a reference for returns, '
        'complaints, or tracking spending habits. The organized and '
        'accessible order history enhances user convenience, supports better '
        'decision-making, and adds transparency to the shopping experience, '
        'making it easier for customers to manage and review their past '
        'transactions anytime.',
    assetPath: AppAssets.history,
  ),
  FeatureDetailItem(
    title: 'Khata Book*',
    description:
        "The 'Khata Page' feature allows customers to purchase or borrow "
        'products on credit, with the due amount recorded securely within the '
        'app. This traditional credit system is digitized to offer '
        'flexibility, especially for trusted and repeat customers. Each '
        'transaction is logged with clear details such as product name, '
        'quantity, date, and total due. Customers can view their outstanding '
        'balance anytime and make payments later through the app or in '
        'person. This feature fosters trust between stores and customers '
        'while ensuring transparency and easy repayment tracking. It is '
        'especially useful for local businesses aiming to offer personalized, '
        'credit-based shopping experiences.',
    assetPath: AppAssets.book,
  ),
  FeatureDetailItem(
    title: 'Pay online*',
    description:
        "The 'Pay Online' feature allows customers to complete their "
        'purchases quickly and securely through digital payment methods. It '
        'supports various options like UPI, credit/debit cards, net banking, '
        'and digital wallets, offering flexibility and convenience. This '
        'feature eliminates the need for cash handling, making the '
        'transaction process faster and more hygienic. Customers receive '
        'instant payment confirmation and digital receipts for their records. '
        'With encryption and secure gateways, the platform ensures safe '
        'transactions. Pay Online enhances the overall shopping experience by '
        'making checkouts smoother, encouraging quicker order processing, and '
        'building trust through transparent and efficient payment solutions.',
    assetPath: AppAssets.pay,
  ),
  FeatureDetailItem(
    title: 'Reviews and feedbacks*',
    description:
        "The 'Reviews and Feedback' feature allows customers to share their "
        'experiences with products and stores after making a purchase. By '
        'leaving ratings and written feedback, users help others make '
        'informed decisions. This transparency builds trust within the '
        'platform, encouraging quality service from store owners. Positive '
        "reviews boost a store's credibility, while constructive feedback "
        'helps vendors improve their offerings. Customers can view ratings '
        'before placing orders, ensuring better choices. The feature promotes '
        'accountability, enhances user satisfaction, and creates a sense of '
        'community. Overall, it plays a crucial role in maintaining service '
        'standards and continuously improving the multi-store experience for '
        'everyone.',
    assetPath: AppAssets.review,
  ),
  FeatureDetailItem(
    title: 'Cancel & Easy returns*',
    description:
        "The 'Cancel and Easy Returns' feature offers customers flexibility "
        'and peace of mind while shopping. If a customer changes their mind '
        'they can easily cancel their order before it is processed. If they '
        'receive a product that is defective or not as expected, they can '
        'initiate a return request. The process is simple, with clear '
        'instructions and minimal steps through the web app. Refunds or '
        'replacements are processed promptly after verification. This feature '
        'builds trust and confidence, encouraging users to shop without '
        'hesitation. By prioritizing customer satisfaction, the platform '
        'ensures a smooth, reliable, and customer-friendly shopping '
        'experience from start to finish.',
    assetPath: AppAssets.cancel,
  ),
  FeatureDetailItem(
    title: 'Door step Delivery*',
    description:
        "The 'Doorstep Delivery' feature offers customers the convenience of "
        'receiving their orders directly at their preferred address. It '
        'eliminates the need to travel or pick up items, saving time and '
        'effort. Once an order is placed, the store processes it and a '
        "delivery partner brings it right to the customer's door. Real-time "
        'tracking and delivery updates ensure transparency and reliability. '
        'This feature is especially beneficial for busy individuals, elderly '
        'customers, or those with mobility issues. By providing fast, safe, '
        'and hassle-free delivery, the platform enhances the overall shopping '
        'experience and increases customer satisfaction and loyalty.',
    assetPath: AppAssets.delivery,
  ),
  FeatureDetailItem(
    title: 'Support',
    description:
        "The 'Support' feature provides customers with timely help and "
        'guidance whenever they face issues or have questions. It includes '
        'options like live chat, email support and helpline numbers, '
        'ensuring users can reach out easily. Whether it is about order '
        'status, payment issues, returns, or app navigation, the support '
        'team is available to assist and resolve concerns efficiently. Quick '
        'and responsive customer support enhances user satisfaction and builds '
        'trust in the platform. It also helps store owners by addressing '
        'customer problems swiftly, ensuring smooth operations. Overall, the '
        'support feature ensures a reliable and stress-free shopping '
        'experience for all users.',
    assetPath: AppAssets.support,
  ),
];

const List<String> benefits = [
  'View available products',
  'View in telugu',
  'Track your orders',
  'Best user experience',
  'Make order reservations',
  'No waiting at stores',
  'Multi store application',
  'Order online',
];

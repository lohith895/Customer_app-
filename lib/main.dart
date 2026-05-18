import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'context/cart_context.dart';
import 'context/wishlist_context.dart';
import 'context/auth_context.dart';
import 'context/location_context.dart';
import 'context/saved_stores_context.dart';
import 'hooks/use_all_businesses.dart';
import 'screens/mobile_home/mobile_home.dart';
import 'screens/mobile_features/mobile_features_page.dart';
import 'screens/mobile_about_us_page.dart';
import 'screens/mobile_search_page.dart';
import 'screens/mobile_wishlist_page.dart'; 
import 'screens/mobile_address_page.dart';
import 'screens/mobile_cancellation_policy_page.dart';
import 'screens/mobile_categories_page.dart';
import 'screens/mobile_category_type_page.dart';
import 'screens/mobile_checkout_page.dart';
import 'screens/mobile_collection_products_page.dart';
import 'screens/mobile_coupons_page.dart';
import 'screens/mobile_asset_gallery_page.dart';
import 'screens/mobile_invoices_page.dart';
import 'screens/mobile_landing_page.dart';
import 'screens/mobile_login_page.dart';
import 'screens/mobile_orders_page.dart';
import 'screens/mobile_order_summary_page.dart';
import 'screens/mobile_profile_page.dart';
import 'screens/mobile_refund_policy_page.dart';
import 'screens/mobile_refunds_page.dart';
import 'screens/mobile_register_page.dart';
import 'screens/mobile_saved_for_later_page.dart';
import 'screens/mobile_saved_stores_page.dart';
import 'screens/mobile_settings_page.dart';
import 'screens/mobile_single_product_page.dart';
import 'screens/mobile_stores_page.dart';
import 'screens/mobile_store_specific_page.dart';
import 'screens/mobile_subcategory_products_page.dart';
import 'screens/mobile_suggest_products_page.dart';
import 'screens/mobile_track_order_page.dart';
import 'screens/mobile_privacy_policy_page.dart';
import 'screens/mobile_terms_of_service_page.dart';


import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase initialization failed: $e");
    // Continue app execution even if Firebase fails
  }

  final prefs = await SharedPreferences.getInstance();
  final visitedLanding = prefs.getString("visitedLanding") == "true";

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartContext()),
        ChangeNotifierProvider(create: (_) => WishlistContext()),
        ChangeNotifierProvider(create: (_) => AuthContext()),
        ChangeNotifierProvider(create: (_) => LocationContext()),
        ChangeNotifierProvider(create: (_) => AllBusinessesProvider()),
        ChangeNotifierProvider(create: (_) => SavedStoresContext()),
      ],
      child: MyApp(initialRoute: visitedLanding ? '/' : '/landing'),
    ),
  );
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ai1 shopping',
      debugShowCheckedModeBanner: false,
      initialRoute: initialRoute,
      onGenerateRoute: (settings) {
        debugPrint("onGenerateRoute: ${settings.name}");
        final uri = Uri.parse(settings.name ?? '/');
        final pathSegments = uri.pathSegments;

        // 1. Handle /products/category?type=grocery
        if (uri.path == '/products/category') {
          final type = uri.queryParameters['type'] ?? uri.queryParameters['category'];
          return MaterialPageRoute(
            builder: (_) => MobileCategoryTypePage(type: type),
            settings: settings,
          );
        }

        // 2. Handle /product/:id
        if (pathSegments.length == 2 && pathSegments[0] == 'product') {
          final id = pathSegments[1];
          return MaterialPageRoute(
            builder: (_) => MobileSingleProductPage(productId: id),
            settings: settings,
          );
        }

        // 3. Handle /restaurant/:id or /suppliers/:id
        if (pathSegments.length == 2 && (pathSegments[0] == 'restaurant' || pathSegments[0] == 'suppliers' || pathSegments[0] == 'grocery' || pathSegments[0] == 'pharmacy' || pathSegments[0] == 'cloth')) {
          final id = pathSegments[1];
          final args = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(
            builder: (_) => MobileStoreSpecificPage(
              storeId: id,
              businessType: args?['businessType'] ?? pathSegments[0],
              initialData: args?['restaurant'],
            ),
            settings: settings,
          );
        }

        // 4. Handle /category/:name
        if (pathSegments.length == 2 && pathSegments[0] == 'category') {
          final name = pathSegments[1];
          final args = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(
            builder: (_) => MobileSubcategoryProductsPage(categoryName: name, initialData: args),
            settings: settings,
          );
        }

        // 5. Handle /products/category with query params
        if (pathSegments.length == 2 && pathSegments[0] == 'products' && pathSegments[1] == 'category') {
          final type = uri.queryParameters['type'];
          return MaterialPageRoute(
            builder: (_) => MobileCategoryTypePage(type: type),
            settings: settings,
          );
        }

        // Fallback to static routes defined in the 'routes' map
        return null;
      },
      routes: {
        '/': (_) => const MobileHome(),
        MobileFeaturesPage.routeName: (_) => const MobileFeaturesPage(),
        MobileAboutUsPage.routeName: (_) => const MobileAboutUsPage(),
        '/search': (_) => const MobileSearchPage(),
        '/wishlist': (_) => const MobileShoppingListPage(),
        '/account/wishlist': (_) => const MobileShoppingListPage(),
        MobileShoppingListPage.routeName: (_) => const MobileShoppingListPage(),
        MobileAddressPage.routeName: (_) => const MobileAddressPage(),
        MobileCancellationPolicyPage.routeName: (_) => const MobileCancellationPolicyPage(),
        MobileCategoriesPage.routeName: (_) => const MobileCategoriesPage(),
        MobileCategoryTypePage.routeName: (_) => const MobileCategoryTypePage(),
        MobileCheckoutPage.routeName: (_) => const MobileCheckoutPage(),
        MobileCollectionProductsPage.routeName: (_) => const MobileCollectionProductsPage(),
        MobileCouponsPage.routeName: (_) => const MobileCouponsPage(),
        MobileAssetGalleryPage.routeName: (_) => const MobileAssetGalleryPage(),
        '/account/invoices': (_) => const MobileInvoicesPage(),
        MobileOrdersPage.routeName: (_) => const MobileOrdersPage(),
        MobileOrderSummaryPage.routeName: (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          return MobileOrderSummaryPage(orderId: args?['orderId'] ?? "");
        },
        MobileProfilePage.routeName: (_) => const MobileProfilePage(),
        MobileRefundPolicyPage.routeName: (_) => const MobileRefundPolicyPage(),
        MobileRefundsPage.routeName: (_) => const MobileRefundsPage(),
        MobileRegisterPage.routeName: (_) => const MobileRegisterPage(),
        MobileSavedForLaterPage.routeName: (_) => const MobileSavedForLaterPage(),
        MobileSavedStoresPage.routeName: (_) => const MobileSavedStoresPage(),
        MobileSettingsPage.routeName: (_) => const MobileSettingsPage(),
        MobilePrivacyPolicyPage.routeName: (_) => const MobilePrivacyPolicyPage(),
        MobileTermsOfServicePage.routeName: (_) => const MobileTermsOfServicePage(),
        '/landing': (_) => const MobileLandingPage(),
        '/login': (_) => const MobileLoginPage(),
        '/stores': (_) => const MobileStoresPage(),
        '/suppliers': (_) => const MobileStoresPage(),
        MobileSuggestProductsPage.routeName: (_) => const MobileSuggestProductsPage(),
        MobileTrackOrderPage.routeName: (context) {
          final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
          return MobileTrackOrderPage(
            orderId: args?['orderId'],
            isPublic: args?['isPublic'] ?? false,
            publicEmail: args?['publicEmail'],
          );
        },
      },
    );
  }
}

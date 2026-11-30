<div align="center">

# 📱 ShopAtB2B: Customer App (Flutter)

**A cross-platform shopping app for a local multi-vendor marketplace (grocery, restaurants, pharmacy, fashion) with live location, order tracking and Google sign-in.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart_3-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase_Auth-FFCA28?style=flat-square&logo=firebase&logoColor=black)
![Google Maps](https://img.shields.io/badge/Google_Maps-4285F4?style=flat-square&logo=googlemaps&logoColor=white)
![Socket.io](https://img.shields.io/badge/Socket.io-010101?style=flat-square&logo=socketdotio&logoColor=white)

Built during my traineeship at **B2B Infotech Pvt. Ltd.** · Backend API: [backend](https://github.com/lohith895/backend)

</div>

---

## ✨ Features

- **Auth:** email / phone registration and login, **Google Sign-In** through Firebase Auth
- **Location-aware shopping:** GPS + geocoding to find nearby stores, saved addresses, Google Maps
- **Browse:** landing and home feeds, categories → sub-categories → products, store pages, collections, carousel banners
- **Search:** product and store search with results pages and product suggestions
- **Cart & checkout:** cart, coupons, order summary, checkout
- **Orders:** order history, **live order tracking** over Socket.io, invoices, refunds
- **Personal:** wishlist, saved-for-later, saved stores, profile and settings
- **Policies:** about, privacy, terms, refund and cancellation pages
- Shimmer loading states, toasts, sharing, deep links

---

## 🏗️ App Architecture

```
lib/
├── main.dart · app.dart       # Entry point, routing, Firebase init
├── api/                       # Base URL / HTTP config
├── services/                  # api_service, firebase_auth_service, firebase_service
├── context/                   # Provider state: auth, cart, location, wishlist, saved stores
├── models/                    # Data models
├── screens/                   # 35+ screens (home, categories, product, cart, checkout, orders, track…)
├── components/ · widgets/     # Reusable UI
├── hooks/ · utils/            # Helpers
└── assets/                    # Images and branding
```

**State management:** Provider · **Networking:** `http` + `socket_io_client` · **Storage:** `shared_preferences`

---

## 🚀 Run Locally

```bash
flutter pub get
flutter run            # Android, iOS, web, macOS, Linux or Windows
```

Point `lib/api/api.dart` at your backend URL, and add your own Firebase config (`flutterfire configure`).

---

## 👨‍💻 Author

**Appala Lohith Venkata Guptha**, Software Engineer
[Portfolio](https://alohith-portfolio.vercel.app/) · [GitHub](https://github.com/lohith895)

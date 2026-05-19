# 🌐 End-to-End System & Workflow Documentation

Welcome to the official developer workflow guide for the **Shopping & Delivery Platform**. This document breaks down how the mobile client (Flutter) and the backend API (Node.js/Express/MongoDB/Socket.IO) interact to power the complete customer and delivery ecosystem.

---

## 🏗️ 1. High-Level Architecture Overview

The system consists of three main components:
1. **Flutter Customer App:** The user-facing cross-platform mobile frontend.
2. **Node.js Express Server:** The central backend REST API and WebSocket hub.
3. **MongoDB Database:** The persistence layer storing products, users, orders, and coordinates.

```mermaid
graph TD
    A[Flutter Mobile Client] -->|HTTP REST Requests| B[Node.js Express Server]
    A <-->|Socket.IO WebSockets| B
    B <-->|Mongoose Queries| C[(MongoDB Database)]
    B -->|Firebase SDK| D[Firebase Admin]
```

---

## 🔄 2. Complete End-to-End Order Lifecycle

Below is the step-by-step workflow of how a customer discovers a product, configures location, applies offers, places an order, and tracks it in real-time.

### Step 1: Browse & Discover 🛍️
* **Featured Sections:** The mobile app displays **New Arrivals**, **Best Sellers**, and **Flash Sales** by querying endpoints like `/api/products/new-arrivals` and `/api/products/hot-selling`.
* **Category Filtering:** Users can tap specialized business categories (Grocery, Pharmacy, Restaurant, Clothing) to load specific products.

### Step 2: Location Setup 📍
To ensure correct delivery pricing and nearby store visibility, the app requires precise coordinates:
```mermaid
sequenceDiagram
    autonumber
    Customer App->>Geolocator: Request Current Location (GPS)
    Geolocator->>Android Settings: forceLocationManager: true (Bypass Play Services Cache)
    Android Settings-->>Geolocator: Return High-Precision Coordinates
    Geolocator-->>Customer App: Update LocationContext State
    Customer App->>Backend API: Save address or calculate distance
```

> [!NOTE]
> Bypassing Play Services' location cache using `forceLocationManager: true` guarantees that emulators and physical devices fetch the exact real-time GPS coordinates without returning outdated cached locations.

---

### Step 3: Add to Cart & Price Evaluation 🛒
The cart engine handles regular items, loose items, pharmacy items, and discounts:

| Item Type | Stock Check Strategy | Pricing Calculation |
| :--- | :--- | :--- |
| **Standard Item** | Decelerates count (e.g. 5 items $\rightarrow$ 4 items) | `Quantity × Unit Price` |
| **Loose/Weighted** | Calculated in base units (Grams/Milliliters) | `Total Price × (Unit Value / 1000) × Quantity` |
| **Pharmacy (Strips)** | Checks strips available | `Strips Count × Strip Price` |
| **Pharmacy (Tablets)**| Checks tablets available in loose stock | `Tablets Sold × Tablet Unit Price` |

* **Promocode & Cart Offers:** Tapping "Apply Coupon" sends a `/api/cart-offers/evaluate` request. The backend calculates:
  * Minimum order limits.
  * User-specific limits (first-order eligibility).
  * Discount amount (flat rate or percentage).

---

### Step 4: Checkout & Order Placement 💳
When a customer clicks **"Place Order"**, the backend runs an atomic check-and-deduct sequence to prevent race conditions:

```mermaid
flowchart TD
    Start([POST /api/orders/place-order]) --> CheckStock{Are items in stock?}
    CheckStock -- No --> Err[Return 400 Out of Stock]
    CheckStock -- Yes --> SanitizePhone[Sanitize customerPhone to positive integer digits]
    SanitizePhone --> CreateOrder[Construct Order Schema Document]
    CreateOrder --> GeoJSONValidate[Format Location Coordinates to strict GeoJSON Point]
    GeoJSONValidate --> SaveDB[Save Order Document to MongoDB]
    SaveDB --> Success([Return 201 Success & Clear Cart])
```

> [!IMPORTANT]
> **Strict GeoJSON Geometries:** MongoDB `2dsphere` indexes strictly forbid additional top-level keys like `name` or `address` inside `restaurantLocation` or `deliveryLocation`. Extra keys must be completely removed, keeping only the standard `type: "Point"` and `coordinates: [longitude, latitude]` format.

---

### Step 5: Real-Time Location Tracking 🚚
Once the order is assigned to a delivery partner, real-time location streaming is initiated via **Socket.IO WebSockets**:

```mermaid
sequenceDiagram
    autonumber
    Customer App->>Socket.IO Server: emit("joinOrderRoom", { orderId })
    Delivery Partner App->>Socket.IO Server: emit("startDeliveryTracking", { orderId })
    Delivery Partner App->>Socket.IO Server: emit("updateDeliveryLocation", { latitude, longitude, heading })
    Socket.IO Server->>MongoDB: Save coordinates in deliveryTrackingHistory
    Socket.IO Server->>Customer App: Broadcast broadcast("deliveryPartnerLocation", data)
    Customer App->>Customer App: Re-draw delivery marker on Map view
```

---

## 🛠️ 3. Core Database Models & Schema Keys

To help you navigate the database, here are the most important models:

### 1. `Order` Model
* **`user`**: Reference to the customer (`User` model).
* **`items`**: Array of sub-documents containing stock deduction rules (`deductQty`, `loose`, `tabletsSold`, etc.).
* **`restaurantLocation` / `deliveryLocation`**: Strict GeoJSON Point fields with a `2dsphere` index.
* **`deliveryTrackingHistory`**: Array of coordinates capturing the driver's route.

### 2. `CustomerAddress` Model
* **`location`**: Strict GeoJSON Point representing saved address coordinates.
* **`phone`**: String representing customer mobile number.

### 3. `Menu` Model
* **`quantity`**: Total atomic units in stock.
* **`looseQuantity`**: Fractional stock (e.g. grams of loose rice remaining).

---

## 💡 Developer Best Practices

> [!TIP]
> **Schema Modifications:** Never change a `2dsphere` indexed field to an arbitrary object. Always ensure standard format: `{ type: "Point", coordinates: [longitude, latitude] }`.

> [!WARNING]
> **Phone Numbers:** Mongoose `Number` type cannot hold special characters. Always strip non-digits `(replace(/\D/g, ''))` before writing to a `Number` schema field.

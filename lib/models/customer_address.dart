class CustomerAddress {
  final String? id;
  final String? fullName;
  final String? phone;
  final String? street;
  final String? city;
  final String? state;
  final String? pincode;
  final String? country;
  final double? latitude;
  final double? longitude;
  final String? label;
  final bool isDefault;
  final bool isCurrentLocation;
  final String? formattedAddress;

  CustomerAddress({
    this.id,
    this.fullName,
    this.phone,
    this.street,
    this.city,
    this.state,
    this.pincode,
    this.country,
    this.latitude,
    this.longitude,
    this.label,
    this.isDefault = false,
    this.isCurrentLocation = false,
    this.formattedAddress,
  });

  factory CustomerAddress.fromJson(Map<String, dynamic> json) {
    return CustomerAddress(
      id: json['_id'] ?? json['id'],
      fullName: json['fullName'],
      phone: json['phone'],
      street: json['street'],
      city: json['city'],
      state: json['state'],
      pincode: json['pincode'],
      country: json['country'] ?? 'India',
      latitude: json['latitude'] is num ? (json['latitude'] as num).toDouble() : null,
      longitude: json['longitude'] is num ? (json['longitude'] as num).toDouble() : null,
      label: json['label'] ?? 'HOME',
      isDefault: json['isDefault'] ?? false,
      isCurrentLocation: json['isCurrentLocation'] ?? false,
      formattedAddress: json['formattedAddress'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'phone': phone,
      'street': street,
      'city': city,
      'state': state,
      'pincode': pincode,
      'country': country,
      'latitude': latitude,
      'longitude': longitude,
      'label': label,
      'isDefault': isDefault,
      'isCurrentLocation': isCurrentLocation,
      'formattedAddress': formattedAddress,
    };
  }

  String get fullStreetAddress {
    return [street, city, state, pincode].where((e) => e != null && e.isNotEmpty).join(', ');
  }
}

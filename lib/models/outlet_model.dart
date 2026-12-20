
import 'package:cloud_firestore/cloud_firestore.dart';

class OutletModel {
  final String outletId;
  final String vendorId;
  final String name;
  final String address;
  final String description;
  final GeoPoint location;
  final bool isOpen;
  final bool isVisible;
  final String openingTime;
  final String closingTime;
  final List<String> operatingDays;
  final String imagePath;
  final String paymentQrPath;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const OutletModel({
    required this.outletId,
    required this.vendorId,
    required this.name,
    required this.address,
    required this.description,
    required this.location,
    required this.isOpen,
    required this.isVisible,
    required this.openingTime,
    required this.closingTime,
    required this.operatingDays,
    required this.imagePath,
    required this.paymentQrPath,
    this.createdAt,
    this.updatedAt,
  });

  // Convert Firestore data into an OutletModel object.
  factory OutletModel.fromMap(
    String outletId,
    Map<String, dynamic> map,
  ) {
    return OutletModel(
      outletId: outletId,
      vendorId: map['vendor_ID'] as String,
      name: map['name'] as String,
      address: map['address'] as String,
      description: map['description'] as String,
      location: map['location'] as GeoPoint,
      isOpen: map['is_open'] as bool,
      isVisible: map['is_visible'] as bool,
      openingTime: map['opening_time'] as String,
      closingTime: map['closing_time'] as String,
      operatingDays: List<String>.from(map['operating_days'] as List),
      imagePath: map['image_path'] as String,
      paymentQrPath: map['payment_qr_path'] as String,
      createdAt: map['created_at'] as Timestamp?,
      updatedAt: map['updated_at'] as Timestamp?,
    );
  }

  // Convert an OutletModel object into a Firestore-compatible Map.
  Map<String, dynamic> toMap() {
    return {
      'vendor_ID': vendorId,
      'name': name,
      'address': address,
      'description': description,
      'location': location,
      'is_open': isOpen,
      'is_visible': isVisible,
      'opening_time': openingTime,
      'closing_time': closingTime,
      'operating_days': operatingDays,
      'image_path': imagePath,
      'payment_qr_path': paymentQrPath,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Helper getters for accessing geographical coordinates.
  double get latitude => location.latitude;
  double get longitude => location.longitude;

  // Helper getters for outlet visibility.
  bool get isHidden => !isVisible;

  // Check whether the outlet is open and publicly visible.
  bool get isOpenAndVisible => isOpen && isVisible;
}

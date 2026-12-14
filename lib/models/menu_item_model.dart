
import 'package:cloud_firestore/cloud_firestore.dart';

class MenuItemModel {
  final String menuItemId;
  final String outletId;
  final String name;
  final String description;
  final int priceSen;
  final String category;
  final bool isAvailable;
  final String imagePath;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const MenuItemModel({
    required this.menuItemId,
    required this.outletId,
    required this.name,
    required this.description,
    required this.priceSen,
    required this.category,
    required this.isAvailable,
    required this.imagePath,
    this.createdAt,
    this.updatedAt,
  });

  // Convert Firestore data into a MenuItemModel object.
  factory MenuItemModel.fromMap(
    String menuItemId,
    Map<String, dynamic> map,
  ) {
    return MenuItemModel(
      menuItemId: menuItemId,
      outletId: map['outlet_ID'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      priceSen: map['price_sen'] as int,
      category: map['category'] as String,
      isAvailable: map['is_available'] as bool,
      imagePath: map['image_path'] as String,
      createdAt: map['created_at'] as Timestamp?,
      updatedAt: map['updated_at'] as Timestamp?,
    );
  }

  // Convert a MenuItemModel object into a Firestore-compatible Map.
  Map<String, dynamic> toMap() {
    return {
      'outlet_ID': outletId,
      'name': name,
      'description': description,
      'price_sen': priceSen,
      'category': category,
      'is_available': isAvailable,
      'image_path': imagePath,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Helper getter for displaying the price in Ringgit.
  String get formattedPrice =>
      'RM${(priceSen / 100).toStringAsFixed(2)}';
}


import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String role;
  final String name;
  final String phoneNo;
  final String email;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const UserModel({
    required this.uid,
    required this.role,
    required this.name,
    required this.phoneNo,
    required this.email,
    this.createdAt,
    this.updatedAt,
  });

  // Convert a Firestore document into a UserModel object.
  factory UserModel.fromMap(
    String uid,
    Map<String, dynamic> map,
  ) {
    return UserModel(
      uid: uid,
      role: map['role'] as String,
      name: map['name'] as String,
      phoneNo: map['phone_no'] as String,
      email: map['email'] as String,
      createdAt: map['created_at'] as Timestamp?,
      updatedAt: map['updated_at'] as Timestamp?,
    );
  }

  // Convert a UserModel object into a Firestore-compatible Map.
  Map<String, dynamic> toMap() {
    return {
      'role': role,
      'name': name,
      'phone_no': phoneNo,
      'email': email,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Helper getters for identifying user roles.
  bool get isCustomer => role == 'customer';
  bool get isVendor => role == 'vendor';
}

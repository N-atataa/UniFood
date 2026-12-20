
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String role;
  final String name;
  final String phoneNo;
  final String email;
  final String approvalStatus;
  final String accountStatus;
  final String? approvedBy;
  final Timestamp? approvedAt;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const UserModel({
    required this.uid,
    required this.role,
    required this.name,
    required this.phoneNo,
    required this.email,
    required this.approvalStatus,
    required this.accountStatus,
    this.approvedBy,
    this.approvedAt,
    this.createdAt,
    this.updatedAt,
  });

  // Convert Firestore data into a UserModel object.
  factory UserModel.fromMap(
      String uid,
      Map<String, dynamic> map,
      ) {
    return UserModel(
      uid: uid,
      role: (map['role'] as String?) ?? 'customer',
      name: (map['name'] as String?) ?? '',
      phoneNo: (map['phone_no'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      approvalStatus: (map['approval_status'] as String?) ?? 'pending',
      accountStatus: (map['account_status'] as String?) ?? 'active',
      approvedBy: map['approved_by'] as String?,
      approvedAt: map['approved_at'] as Timestamp?,
      createdAt: map['created_at'] as Timestamp?,
      updatedAt: map['updated_at'] as Timestamp?,
    );
  }

  // Convert a UserModel into a Firestore-compatible Map.
  Map<String, dynamic> toMap() {
    return {
      'role': role,
      'name': name,
      'phone_no': phoneNo,
      'email': email,
      'approval_status': approvalStatus,
      'account_status': accountStatus,
      'approved_by': approvedBy,
      'approved_at': approvedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Helper getters for user roles.
  bool get isCustomer => role == 'customer';
  bool get isVendor => role == 'vendor';
  bool get isAdmin => role == 'admin';

  // Helper getters for approval statuses.
  bool get isPending => approvalStatus == 'pending';
  bool get isApproved => approvalStatus == 'approved';
  bool get isRejected => approvalStatus == 'rejected';

  // Helper getters for account statuses.
  bool get isActive => accountStatus == 'active';
  bool get isSuspended => accountStatus == 'suspended';

  // Helper getters for role-based access.
  bool get canAccessCustomerFeatures =>
      isCustomer && isApproved && isActive;

  bool get canAccessVendorFeatures =>
      isVendor && isApproved && isActive;

  bool get canAccessAdminFeatures =>
      isAdmin && isApproved && isActive;
}

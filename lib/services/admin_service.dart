import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/outlet_model.dart';
import '../models/user_model.dart';
import 'user_service.dart';
import '../models/admin_dashboard_stats.dart';

class AdminService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserService _userService = UserService();

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _outlets =>
      _firestore.collection('outlets');

  // ==========================================
  // ADMIN ACCESS VALIDATION
  // ==========================================

  Future<String> _requireAdminAccess() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Please sign in first.');
    }

    if (!await _userService.canAccessAdminFeatures()) {
      throw StateError('An active administrator account is required.');
    }

    _ensureSameAdmin(uid);

    return uid;
  }

  void _ensureSameAdmin(String adminId) {
    if (_auth.currentUser?.uid != adminId) {
      throw StateError('Authentication state has changed.');
    }
  }

  // ==========================================
  // USER QUERY HELPERS
  // ==========================================

  void _validateUserFilters({
    String? role,
    String? approvalStatus,
    String? accountStatus,
  }) {
    if (role != null && !['customer', 'vendor', 'admin'].contains(role)) {
      throw ArgumentError('Invalid user role.');
    }

    if (approvalStatus != null &&
        !['pending', 'approved', 'rejected'].contains(approvalStatus)) {
      throw ArgumentError('Invalid approval status.');
    }

    if (accountStatus != null &&
        !['active', 'suspended'].contains(accountStatus)) {
      throw ArgumentError('Invalid account status.');
    }
  }

  List<UserModel> _mapAndFilterUsers(
    QuerySnapshot<Map<String, dynamic>> snapshot, {
    String? role,
    String? approvalStatus,
    String? accountStatus,
    String query = '',
  }) {
    final keyword = query.trim().toLowerCase();

    final users = snapshot.docs
        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
        .where((user) {
          if (role != null && user.role != role) {
            return false;
          }

          if (approvalStatus != null && user.approvalStatus != approvalStatus) {
            return false;
          }

          if (accountStatus != null && user.accountStatus != accountStatus) {
            return false;
          }

          if (keyword.isEmpty) {
            return true;
          }

          return user.name.toLowerCase().contains(keyword) ||
              user.email.toLowerCase().contains(keyword) ||
              user.phoneNo.toLowerCase().contains(keyword) ||
              user.uid.toLowerCase().contains(keyword);
        })
        .toList();

    // Most recently registered users first.
    users.sort((a, b) {
      final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;

      final comparison = bTime.compareTo(aTime);

      if (comparison != 0) {
        return comparison;
      }

      return a.uid.compareTo(b.uid);
    });

    return users;
  }

  // ==========================================
  // USER RETRIEVAL
  // ==========================================

  Future<List<UserModel>> getUsers({
    String? role,
    String? approvalStatus,
    String? accountStatus,
    String query = '',
  }) async {
    final adminId = await _requireAdminAccess();

    _validateUserFilters(
      role: role,
      approvalStatus: approvalStatus,
      accountStatus: accountStatus,
    );

    final snapshot = await _users.get(const GetOptions(source: Source.server));

    _ensureSameAdmin(adminId);

    return _mapAndFilterUsers(
      snapshot,
      role: role,
      approvalStatus: approvalStatus,
      accountStatus: accountStatus,
      query: query,
    );
  }

  Stream<List<UserModel>> watchUsers({
    String? role,
    String? approvalStatus,
    String? accountStatus,
    String query = '',
  }) async* {
    final adminId = await _requireAdminAccess();

    _validateUserFilters(
      role: role,
      approvalStatus: approvalStatus,
      accountStatus: accountStatus,
    );

    yield* _users.snapshots().map((snapshot) {
      _ensureSameAdmin(adminId);

      return _mapAndFilterUsers(
        snapshot,
        role: role,
        approvalStatus: approvalStatus,
        accountStatus: accountStatus,
        query: query,
      );
    });
  }

  Future<UserModel?> getUserById(String uid) async {
    final adminId = await _requireAdminAccess();

    if (uid.trim().isEmpty) {
      throw ArgumentError('Invalid user ID.');
    }

    final user = await _userService.getUserById(uid);

    _ensureSameAdmin(adminId);

    return user;
  }

  Stream<UserModel?> watchUserById(String uid) async* {
    final adminId = await _requireAdminAccess();

    if (uid.trim().isEmpty) {
      throw ArgumentError('Invalid user ID.');
    }

    yield* _userService.watchUserById(uid).map((user) {
      _ensureSameAdmin(adminId);
      return user;
    });
  }

  // ==========================================
  // VENDOR APPROVAL MANAGEMENT
  // ==========================================

  Future<void> _updateVendorApproval({
    required String vendorId,
    required bool approve,
  }) async {
    final adminId = await _requireAdminAccess();

    if (vendorId.trim().isEmpty) {
      throw ArgumentError('Invalid vendor ID.');
    }

    final vendorRef = _users.doc(vendorId);

    await _firestore.runTransaction<void>((transaction) async {
      _ensureSameAdmin(adminId);

      final snapshot = await transaction.get(vendorRef);

      _ensureSameAdmin(adminId);

      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Vendor account does not exist.');
      }

      final vendor = UserModel.fromMap(snapshot.id, data);

      if (!vendor.isVendor) {
        throw StateError('The selected account is not a vendor.');
      }

      if (!vendor.isPending) {
        throw StateError('Only pending vendor applications can be reviewed.');
      }

      transaction.update(vendorRef, {
        'approval_status': approve ? 'approved' : 'rejected',
        'approved_by': approve ? adminId : null,
        'approved_at': approve ? FieldValue.serverTimestamp() : null,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> approveVendor(String vendorId) {
    return _updateVendorApproval(vendorId: vendorId, approve: true);
  }

  Future<void> rejectVendor(String vendorId) {
    return _updateVendorApproval(vendorId: vendorId, approve: false);
  }

  // ==========================================
  // ACCOUNT STATUS MANAGEMENT
  // ==========================================

  Future<void> _updateAccountStatus({
    required String userId,
    required String newStatus,
  }) async {
    final adminId = await _requireAdminAccess();

    if (userId.trim().isEmpty) {
      throw ArgumentError('Invalid user ID.');
    }

    if (!['active', 'suspended'].contains(newStatus)) {
      throw ArgumentError('Invalid account status.');
    }

    final userRef = _users.doc(userId);

    await _firestore.runTransaction<void>((transaction) async {
      _ensureSameAdmin(adminId);

      final snapshot = await transaction.get(userRef);

      _ensureSameAdmin(adminId);

      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('User account does not exist.');
      }

      final user = UserModel.fromMap(snapshot.id, data);

      if (!user.isCustomer && !user.isVendor) {
        throw StateError('Only customer and vendor accounts can be managed.');
      }

      if (user.accountStatus == newStatus) {
        return;
      }

      final outletRef = _outlets.doc(userId);

      final outletSnapshot = user.isVendor && newStatus == 'suspended'
          ? await transaction.get(outletRef)
          : null;

      _ensureSameAdmin(adminId);

      transaction.update(userRef, {
        'account_status': newStatus,
        'updated_at': FieldValue.serverTimestamp(),
      });

      if (outletSnapshot?.exists == true) {
        transaction.update(outletRef, {
          'is_open': false,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> suspendAccount(String userId) {
    return _updateAccountStatus(userId: userId, newStatus: 'suspended');
  }

  Future<void> reactivateAccount(String userId) {
    return _updateAccountStatus(userId: userId, newStatus: 'active');
  }

  // ==========================================
  // OUTLET QUERY HELPERS
  // ==========================================

  List<OutletModel> _mapAndFilterOutlets(
    QuerySnapshot<Map<String, dynamic>> snapshot, {
    bool? isVisible,
    bool? isOpen,
    String query = '',
  }) {
    final keyword = query.trim().toLowerCase();

    final outlets = snapshot.docs
        .map((doc) => OutletModel.fromMap(doc.id, doc.data()))
        .where((outlet) {
          if (isVisible != null && outlet.isVisible != isVisible) {
            return false;
          }

          if (isOpen != null && outlet.isOpen != isOpen) {
            return false;
          }

          if (keyword.isEmpty) {
            return true;
          }

          return outlet.name.toLowerCase().contains(keyword) ||
              outlet.address.toLowerCase().contains(keyword) ||
              outlet.description.toLowerCase().contains(keyword) ||
              outlet.outletId.toLowerCase().contains(keyword) ||
              outlet.vendorId.toLowerCase().contains(keyword);
        })
        .toList();

    // Sort outlets alphabetically.
    outlets.sort((a, b) {
      final comparison = a.name.toLowerCase().compareTo(b.name.toLowerCase());

      if (comparison != 0) {
        return comparison;
      }

      return a.outletId.compareTo(b.outletId);
    });

    return outlets;
  }

  // ==========================================
  // OUTLET RETRIEVAL
  // ==========================================

  Future<List<OutletModel>> getOutlets({
    bool? isVisible,
    bool? isOpen,
    String query = '',
  }) async {
    final adminId = await _requireAdminAccess();

    final snapshot = await _outlets.get(
      const GetOptions(source: Source.server),
    );

    _ensureSameAdmin(adminId);

    return _mapAndFilterOutlets(
      snapshot,
      isVisible: isVisible,
      isOpen: isOpen,
      query: query,
    );
  }

  Stream<List<OutletModel>> watchOutlets({
    bool? isVisible,
    bool? isOpen,
    String query = '',
  }) async* {
    final adminId = await _requireAdminAccess();

    yield* _outlets.snapshots().map((snapshot) {
      _ensureSameAdmin(adminId);

      return _mapAndFilterOutlets(
        snapshot,
        isVisible: isVisible,
        isOpen: isOpen,
        query: query,
      );
    });
  }

  Future<OutletModel?> getOutletById(String outletId) async {
    final adminId = await _requireAdminAccess();

    if (outletId.trim().isEmpty) {
      throw ArgumentError('Invalid outlet ID.');
    }

    final snapshot = await _outlets
        .doc(outletId)
        .get(const GetOptions(source: Source.server));

    _ensureSameAdmin(adminId);

    final data = snapshot.data();

    if (!snapshot.exists || data == null) {
      return null;
    }

    return OutletModel.fromMap(snapshot.id, data);
  }

  Stream<OutletModel?> watchOutletById(String outletId) async* {
    final adminId = await _requireAdminAccess();

    if (outletId.trim().isEmpty) {
      throw ArgumentError('Invalid outlet ID.');
    }

    yield* _outlets.doc(outletId).snapshots().map((snapshot) {
      _ensureSameAdmin(adminId);

      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        return null;
      }

      return OutletModel.fromMap(snapshot.id, data);
    });
  }

  // ==========================================
  // OUTLET VISIBILITY MANAGEMENT
  // ==========================================

  Future<void> setOutletVisibility({
    required String outletId,
    required bool isVisible,
  }) async {
    final adminId = await _requireAdminAccess();

    if (outletId.trim().isEmpty) {
      throw ArgumentError('Invalid outlet ID.');
    }

    final outletRef = _outlets.doc(outletId);

    await _firestore.runTransaction<void>((transaction) async {
      _ensureSameAdmin(adminId);

      final snapshot = await transaction.get(outletRef);

      _ensureSameAdmin(adminId);

      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Outlet does not exist.');
      }

      final outlet = OutletModel.fromMap(snapshot.id, data);

      if (outlet.isVisible == isVisible) {
        return;
      }

      transaction.update(outletRef, {
        'is_visible': isVisible,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ==========================================
  // ADMIN DASHBOARD STATISTICS
  // ==========================================

  Future<AdminDashboardStats> getDashboardStats() async {
    final adminId = await _requireAdminAccess();

    final snapshots = await Future.wait([
      _users.get(const GetOptions(source: Source.server)),
      _outlets.get(const GetOptions(source: Source.server)),
    ]);

    _ensureSameAdmin(adminId);

    final users = snapshots[0].docs
        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
        .toList();

    final outlets = snapshots[1].docs
        .map((doc) => OutletModel.fromMap(doc.id, doc.data()))
        .toList();

    final vendors = users.where((user) => user.isVendor).toList();

    return AdminDashboardStats(
      totalUsers: users.length,
      totalCustomers: users.where((user) => user.isCustomer).length,
      totalVendors: vendors.length,
      totalAdmins: users.where((user) => user.isAdmin).length,

      activeUsers: users.where((user) => user.isActive).length,
      suspendedUsers: users.where((user) => user.isSuspended).length,

      pendingVendors: vendors.where((vendor) => vendor.isPending).length,
      approvedVendors: vendors.where((vendor) => vendor.isApproved).length,
      rejectedVendors: vendors.where((vendor) => vendor.isRejected).length,

      totalOutlets: outlets.length,
      visibleOutlets: outlets.where((outlet) => outlet.isVisible).length,
      hiddenOutlets: outlets.where((outlet) => outlet.isHidden).length,
      openVisibleOutlets: outlets
          .where((outlet) => outlet.isOpenAndVisible)
          .length,
    );
  }
}

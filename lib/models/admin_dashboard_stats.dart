class AdminDashboardStats {
  final int totalUsers;
  final int totalCustomers;
  final int totalVendors;
  final int totalAdmins;

  final int activeUsers;
  final int suspendedUsers;

  final int pendingVendors;
  final int approvedVendors;
  final int rejectedVendors;

  final int totalOutlets;
  final int visibleOutlets;
  final int hiddenOutlets;
  final int openVisibleOutlets;

  const AdminDashboardStats({
    required this.totalUsers,
    required this.totalCustomers,
    required this.totalVendors,
    required this.totalAdmins,
    required this.activeUsers,
    required this.suspendedUsers,
    required this.pendingVendors,
    required this.approvedVendors,
    required this.rejectedVendors,
    required this.totalOutlets,
    required this.visibleOutlets,
    required this.hiddenOutlets,
    required this.openVisibleOutlets,
  });
}

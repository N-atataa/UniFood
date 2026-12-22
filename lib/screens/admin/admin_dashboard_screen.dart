import 'package:material_ui/material_ui.dart';

import '../account_profile.dart';

import '../../models/outlet_model.dart';
import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../widgets/unifood_logo.dart';
import 'admin_account_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.onGoToAccounts,
    this.onReady,
    this.onHelp,
  });
  final VoidCallback? onReady, onHelp;

  final VoidCallback onGoToAccounts;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const String _bannerAsset = 'assets/images/admin/pavilion_banner.webp';
  static const String _backgroundAsset =
      'assets/images/admin/unimas_graphic.webp';

  final AdminService _adminService = AdminService();
  late final Stream<List<UserModel>> _usersStream;
  late final Stream<List<OutletModel>> _outletsStream;

  @override
  void initState() {
    super.initState();
    _usersStream = _adminService.watchUsers();
    _outletsStream = _adminService.watchOutlets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 76,
        titleSpacing: 8,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: UniFoodLogo(),
        ),
        title: const Text('Admin Dashboard'),
        actions: [
          if (widget.onHelp != null)
            IconButton(
              tooltip: 'Help: Quick Guide',
              onPressed: widget.onHelp,
              icon: const Icon(Icons.help_outline),
            ),
          AccountButton(onGuide: widget.onHelp),
        ],
        surfaceTintColor: Colors.transparent,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 80% transparency (0.20 opacity) page background.
          Opacity(
            opacity: 0.20,
            child: Image.asset(
              _backgroundAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          Container(color: const Color(0xFFF9FBF8).withValues(alpha: 0.50)),
          StreamBuilder<List<UserModel>>(
            stream: _usersStream,
            builder: (context, userSnap) {
              return StreamBuilder<List<OutletModel>>(
                stream: _outletsStream,
                builder: (context, outletSnap) {
                  if (userSnap.hasError || outletSnap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Error loading dashboard: ${userSnap.error ?? outletSnap.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  if (!userSnap.hasData || !outletSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  widget.onReady?.call();
                  final users = userSnap.data!;
                  final outlets = outletSnap.data!;

                  final customersCount = users
                      .where((u) => u.isCustomer)
                      .length;
                  final vendorsCount = users.where((u) => u.isVendor).length;
                  final outletsCount = outlets.length;

                  final pendingVendors = users
                      .where((u) => u.isVendor && u.isPending)
                      .toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      _WelcomeBanner(assetPath: _bannerAsset),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'Customers',
                              value: '$customersCount',
                              icon: Icons.person,
                              backgroundColor: const Color(0xFFE6F4EA),
                              accentColor: const Color(0xFF1E5631),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatCard(
                              label: 'Vendors',
                              value: '$vendorsCount',
                              icon: Icons.store,
                              backgroundColor: const Color(0xFFFFF6D6),
                              accentColor: const Color(0xFF8A5A00),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatCard(
                              label: 'Outlets',
                              value: '$outletsCount',
                              icon: Icons.restaurant,
                              backgroundColor: const Color(0xFFE3F2EC),
                              accentColor: const Color(0xFF164A3C),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Pending Vendor Approvals (${pendingVendors.length})',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: widget.onGoToAccounts,
                            child: const Text('All Accounts'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (pendingVendors.isEmpty)
                        Card(
                          color: Colors.white.withValues(alpha: 0.92),
                          child: const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No pending vendor registrations.'),
                          ),
                        )
                      else
                        ...pendingVendors.map(
                          (vendor) => Card(
                            color: Colors.white.withValues(alpha: 0.94),
                            child: ListTile(
                              leading: const Icon(Icons.pending_actions),
                              title: Text(vendor.name),
                              subtitle: Text(
                                '${vendor.email} \u2022 ${vendor.phoneNo}',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AdminAccountDetailScreen(
                                      uid: vendor.uid,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            assetPath,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, _, _) =>
                Container(color: const Color(0xFF1B4D3E)),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF0F2E24).withValues(alpha: 0.72),
                  const Color(0xFF0F2E24).withValues(alpha: 0.30),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Hello !',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Welcome back, Admin — UniFood overview',
                  style: TextStyle(
                    color: Color(0xFFFFF8E1),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.backgroundColor,
    required this.accentColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color backgroundColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: accentColor),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: accentColor, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            style: TextStyle(
              color: accentColor.withValues(alpha: 0.88),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../models/outlet_model.dart';
import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import 'admin_account_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key, required this.onGoToAccounts});

  final VoidCallback onGoToAccounts;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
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
      appBar: AppBar(title: const Text('Admin Dashboard')),
      body: StreamBuilder<List<UserModel>>(
        stream: _usersStream,
        builder: (context, userSnap) {
          return StreamBuilder<List<OutletModel>>(
            stream: _outletsStream,
            builder: (context, outletSnap) {
              if (userSnap.hasError || outletSnap.hasError) {
                return Center(
                  child: Text(
                    'Error loading dashboard: ${userSnap.error ?? outletSnap.error}',
                  ),
                );
              }

              if (!userSnap.hasData || !outletSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final users = userSnap.data!;
              final outlets = outletSnap.data!;

              final customersCount = users.where((u) => u.isCustomer).length;
              final vendorsCount = users.where((u) => u.isVendor).length;
              final outletsCount = outlets.length;

              final pendingVendors = users
                  .where((u) => u.isVendor && u.isPending)
                  .toList();

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Customers',
                          value: '$customersCount',
                          icon: Icons.person,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Vendors',
                          value: '$vendorsCount',
                          icon: Icons.store,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Outlets',
                          value: '$outletsCount',
                          icon: Icons.restaurant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pending Vendor Approvals (${pendingVendors.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton(
                        onPressed: widget.onGoToAccounts,
                        child: const Text('All Accounts'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (pendingVendors.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No pending vendor registrations.'),
                      ),
                    )
                  else
                    ...pendingVendors.map(
                      (vendor) => Card(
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
                                builder: (_) =>
                                    AdminAccountDetailScreen(uid: vendor.uid),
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
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 6),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            Text(label),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import 'admin_account_detail_screen.dart';

class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({super.key});

  @override
  State<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends State<AdminAccountsScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<UserModel>> _usersStream;

  String _search = '';
  String _roleFilter = 'all'; // all | customer | vendor
  String _approvalFilter = 'all'; // all | pending | approved | rejected

  @override
  void initState() {
    super.initState();
    _usersStream = _adminService.watchUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account Management')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name, email, or phone...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final role in ['all', 'customer', 'vendor'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('Role: $role'),
                      selected: _roleFilter == role,
                      onSelected: (_) => setState(() => _roleFilter = role),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final status in ['all', 'pending', 'approved', 'rejected'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text('Approval: $status'),
                      selected: _approvalFilter == status,
                      onSelected: (_) =>
                          setState(() => _approvalFilter = status),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _usersStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final filtered = snapshot.data!.where((user) {
                  final matchesRole =
                      _roleFilter == 'all' || user.role == _roleFilter;
                  final matchesApproval =
                      _approvalFilter == 'all' ||
                      user.approvalStatus == _approvalFilter;
                  final matchesSearch =
                      _search.isEmpty ||
                      user.name.toLowerCase().contains(_search) ||
                      user.email.toLowerCase().contains(_search) ||
                      user.phoneNo.toLowerCase().contains(_search);
                  return matchesRole && matchesApproval && matchesSearch;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No matching accounts.'));
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    return ListTile(
                      title: Text(user.name),
                      subtitle: Text(
                        '${user.role.toUpperCase()} • Account: ${user.accountStatus} • Approval: ${user.approvalStatus}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                AdminAccountDetailScreen(uid: user.uid),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

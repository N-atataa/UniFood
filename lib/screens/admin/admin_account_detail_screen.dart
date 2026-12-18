import 'package:material_ui/material_ui.dart';

import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../services/user_service.dart';

class AdminAccountDetailScreen extends StatefulWidget {
  const AdminAccountDetailScreen({super.key, required this.uid});

  final String uid;

  @override
  State<AdminAccountDetailScreen> createState() =>
      _AdminAccountDetailScreenState();
}

class _AdminAccountDetailScreenState extends State<AdminAccountDetailScreen> {
  final UserService _userService = UserService();
  final AdminService _adminService = AdminService();
  bool _isBusy = false;

  Future<void> _runAction(Future<void> Function() action, String msg) async {
    setState(() => _isBusy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account Details')),
      body: StreamBuilder<UserModel?>(
        stream: _userService.watchUserById(widget.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text('UID: ${user.uid}'),
                      Text('Role: ${user.role}'),
                      Text('Email: ${user.email}'),
                      Text('Phone: ${user.phoneNo}'),
                      Text('Account Status: ${user.accountStatus}'),
                      Text('Approval Status: ${user.approvalStatus}'),
                      if (user.approvedBy != null)
                        Text('Approved By: ${user.approvedBy}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (user.isVendor) ...[
                Text(
                  'Vendor Registration Review',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _isBusy
                            ? null
                            : () => _runAction(
                                  () => _adminService.setVendorApproval(
                                    uid: user.uid,
                                    approvalStatus: 'approved',
                                  ),
                                  'Vendor approved.',
                                ),
                        child: const Text('Approve'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isBusy
                            ? null
                            : () => _runAction(
                                  () => _adminService.setVendorApproval(
                                    uid: user.uid,
                                    approvalStatus: 'rejected',
                                  ),
                                  'Vendor rejected.',
                                ),
                        child: const Text('Reject'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'Account Status Control',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (user.isActive)
                FilledButton.tonal(
                  onPressed: _isBusy
                      ? null
                      : () => _runAction(
                            () => _adminService.setAccountStatus(
                              uid: user.uid,
                              accountStatus: 'suspended',
                            ),
                            'Account suspended.',
                          ),
                  child: const Text('Suspend Account'),
                )
              else
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _runAction(
                            () => _adminService.setAccountStatus(
                              uid: user.uid,
                              accountStatus: 'active',
                            ),
                            'Account reactivated.',
                          ),
                  child: const Text('Reactivate Account'),
                ),
            ],
          );
        },
      ),
    );
  }
}
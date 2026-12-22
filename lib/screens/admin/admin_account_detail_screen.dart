import 'package:material_ui/material_ui.dart';

import '../../theme/unifood_theme.dart';

import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../widgets/unifood_logo.dart';

class AdminAccountDetailScreen extends StatefulWidget {
  const AdminAccountDetailScreen({super.key, required this.uid});

  final String uid;

  @override
  State<AdminAccountDetailScreen> createState() =>
      _AdminAccountDetailScreenState();
}

class _AdminAccountDetailScreenState extends State<AdminAccountDetailScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<UserModel?> _userStream;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _userStream = _adminService.watchUserById(widget.uid);
  }

  Future<void> _runAction(Future<void> Function() action, String msg) async {
    if (_isBusy) return;

    setState(() => _isBusy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Action failed: $e')));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    const brandGreen = Color(0xFF1E5631);
    const softGreenBg = Color(0xFFE8F4EC);
    const softAmberBg = Color(0xFFFFF4D6);
    const softAmberFg = Color(0xFF8A5A00);
    const borderColor = Color(0xFFE5ECE7);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Account Details'),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: UniFoodLogo()),
        ],
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderColor, height: 1),
        ),
      ),
      body: StreamBuilder<UserModel?>(
        stream: _userStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data;

          if (user == null) {
            return const Center(child: Text('Account not found.'));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: user.isVendor ? softAmberBg : softGreenBg,
                    foregroundColor: user.isVendor ? softAmberFg : brandGreen,
                    child: Text(
                      _initials(user.name),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            UfStatusPill(
                              label: user.isAdmin
                                  ? 'Administrator'
                                  : user.isVendor
                                  ? 'Vendor'
                                  : user.isCustomer
                                  ? 'Customer'
                                  : user.role,
                              tone: user.isAdmin
                                  ? UfTone.admin
                                  : user.isVendor
                                  ? UfTone.positive
                                  : user.isCustomer
                                  ? UfTone.info
                                  : UfTone.neutral,
                            ),
                            UfStatusPill(
                              label: switch (user.approvalStatus) {
                                'pending' => 'Pending Approval',
                                'approved' => 'Approved',
                                'rejected' => 'Rejected',
                                _ => user.approvalStatus,
                              },
                              tone: switch (user.approvalStatus) {
                                'pending' => UfTone.progress,
                                'approved' => UfTone.positive,
                                'rejected' => UfTone.negative,
                                _ => UfTone.neutral,
                              },
                            ),
                            UfStatusPill(
                              label: user.isActive
                                  ? 'Active'
                                  : user.isSuspended
                                  ? 'Suspended'
                                  : user.accountStatus,
                              tone: user.isActive
                                  ? UfTone.positive
                                  : user.isSuspended
                                  ? UfTone.negative
                                  : UfTone.neutral,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const _SectionLabel('Contact & Profile'),
              _DetailRow(label: 'Email', value: user.email),
              _DetailRow(label: 'Phone', value: user.phoneNo),
              _DetailRow(label: 'Role', value: user.role),
              _DetailRow(label: 'Account Status', value: user.accountStatus),
              _DetailRow(label: 'Approval Status', value: user.approvalStatus),
              const SizedBox(height: 20),
              const _SectionLabel('System Metadata'),
              _DetailRow(label: 'User ID', value: user.uid, monospace: true),
              if (user.approvedBy != null)
                _DetailRow(
                  label: 'Approved By',
                  value: user.approvedBy!,
                  monospace: true,
                ),
              if (user.isVendor && user.isPending) ...[
                const SizedBox(height: 24),
                const _SectionLabel('Vendor Registration Review'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _isBusy
                            ? null
                            : () => _runAction(
                                () => _adminService.approveVendor(user.uid),
                                'Vendor approved.',
                              ),
                        style: FilledButton.styleFrom(
                          backgroundColor: UfColors.positiveAction,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Approve'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isBusy
                            ? null
                            : () async {
                                final ok = await _confirmAction(
                                  title: 'Reject Vendor',
                                  message:
                                      'Reject ${user.name}\'s vendor registration?',
                                  confirmLabel: 'Reject',
                                );
                                if (!ok) return;
                                await _runAction(
                                  () => _adminService.rejectVendor(user.uid),
                                  'Vendor rejected.',
                                );
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: UfColors.destructiveAction,
                          side: const BorderSide(
                            color: UfColors.destructiveBorder,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                  ],
                ),
              ],
              if (user.isCustomer || user.isVendor) ...[
                const SizedBox(height: 24),
                const _SectionLabel('Account Status Control'),
                const SizedBox(height: 10),
                if (user.isActive)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: _isBusy
                          ? null
                          : () async {
                              final ok = await _confirmAction(
                                title: 'Suspend Account',
                                message:
                                    'Suspend ${user.name}? They will lose access until reactivated.',
                                confirmLabel: 'Suspend',
                              );
                              if (!ok) return;
                              await _runAction(
                                () => _adminService.suspendAccount(user.uid),
                                'Account suspended.',
                              );
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: UfColors.negativeBg,
                        foregroundColor: UfColors.destructiveAction,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Suspend Account'),
                    ),
                  )
                else if (user.isSuspended)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isBusy
                          ? null
                          : () => _runAction(
                              () => _adminService.reactivateAccount(user.uid),
                              'Account reactivated.',
                            ),
                      style: FilledButton.styleFrom(
                        backgroundColor: UfColors.positiveAction,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Reactivate Account'),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: Color(0xFF64726B),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEDF2EF))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF64726B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13.5,
                color: const Color(0xFF1A2420),
                fontWeight: FontWeight.w500,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../theme/unifood_theme.dart';
import '../widgets/top_notification.dart';
import '../widgets/unifood_logo.dart';

class AccountButton extends StatelessWidget {
  const AccountButton({
    super.key,
    this.onGuide,
    this.enabled = true,
    this.setup = false,
  });
  final VoidCallback? onGuide;
  final bool enabled;
  final bool setup;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Account profile',
    icon: const Icon(Icons.account_circle_outlined),
    onPressed: !enabled
        ? null
        : () async {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => _AccountProfile(setup: setup)),
            );
          },
  );
}

class _AccountProfile extends StatefulWidget {
  const _AccountProfile({required this.setup});

  final bool setup;

  @override
  State<_AccountProfile> createState() => _AccountProfileState();
}

class _AccountProfileState extends State<_AccountProfile> {
  late final _profile = UserService().watchCurrentUser();
  bool _busy = false;
  Future<void> _logout() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of UniFood?'),
        content: widget.setup
            ? const Text('Logging out discards unsaved outlet setup details.')
            : null,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await AuthService().logout();
    } catch (_) {
      if (mounted) {
        showTopNotification(
          context,
          'Unable to log out. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Account Profile'),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: UniFoodLogo()),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                StreamBuilder(
                  stream: _profile,
                  builder: (context, snapshot) {
                    final user = snapshot.data;
                    if (snapshot.hasError) {
                      return const Text('Unable to load account details.');
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LinearProgressIndicator(
                        semanticsLabel: 'Loading account details',
                      );
                    }
                    if (user == null) {
                      return const Text('No account details available.');
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: const Color(0xFFE8F4EC),
                              foregroundColor: UfColors.navy,
                              child: Text(
                                _initials(user.name),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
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
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 6),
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
                        const SizedBox(height: 28),
                        const Text(
                          'ACCOUNT DETAILS',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: Color(0xFF64726B),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _ProfileRow(label: 'Email', value: user.email),
                        _ProfileRow(label: 'Phone', value: user.phoneNo),
                        _ProfileRow(label: 'Role', value: user.role),
                        _ProfileRow(label: 'Status', value: user.accountStatus),
                        _ProfileRow(
                          label: 'User ID',
                          value: user.uid,
                          monospace: true,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: UfColors.destructiveAction,
              side: const BorderSide(color: UfColors.destructiveBorder),
            ),
            onPressed: _busy ? null : _logout,
            icon: const Icon(Icons.logout),
            label: Text(_busy ? 'Logging out…' : 'Log Out'),
          ),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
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
            width: 100,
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

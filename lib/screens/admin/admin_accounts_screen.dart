import 'package:material_ui/material_ui.dart';

import '../../theme/unifood_theme.dart';

import '../account_profile.dart';

import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../widgets/unifood_logo.dart';
import 'admin_account_detail_screen.dart';

class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({super.key, this.onHelp});
  final VoidCallback? onHelp;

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
    const softRoseFg = Color(0xFF9B2C2C);
    const borderColor = Color(0xFFE5ECE7);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Help: Quick Guide',
            icon: const Icon(Icons.help_outline),
            onPressed: widget.onHelp,
          ),
          AccountButton(onGuide: widget.onHelp),
        ],
        leadingWidth: 76,
        titleSpacing: 8,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: UniFoodLogo(),
        ),
        title: const Text('Account Management'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderColor, height: 1),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search name, email, or phone',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF8FAF9),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: borderColor),
                ),
              ),
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (final role in ['all', 'customer', 'vendor'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        role == 'all'
                            ? 'All roles'
                            : role[0].toUpperCase() + role.substring(1),
                      ),
                      selected: _roleFilter == role,
                      backgroundColor: Colors.white,
                      selectedColor: softGreenBg,
                      side: BorderSide(
                        color: _roleFilter == role
                            ? brandGreen.withValues(alpha: 0.35)
                            : borderColor,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _roleFilter == role
                            ? brandGreen
                            : const Color(0xFF4A5550),
                      ),
                      onSelected: (_) => setState(() => _roleFilter = role),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Row(
              children: [
                for (final status in ['all', 'pending', 'approved', 'rejected'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(
                        status == 'all'
                            ? 'All status'
                            : status[0].toUpperCase() + status.substring(1),
                      ),
                      selected: _approvalFilter == status,
                      backgroundColor: Colors.white,
                      selectedColor: const Color(0xFFF1F4F2),
                      side: BorderSide(
                        color: _approvalFilter == status
                            ? const Color(0xFF33413B)
                            : borderColor,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: _approvalFilter == status
                            ? const Color(0xFF1A2420)
                            : const Color(0xFF5C6963),
                      ),
                      onSelected: (_) =>
                          setState(() => _approvalFilter = status),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: borderColor),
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

                final allUsers = snapshot.data!;
                final filtered = allUsers.where((user) {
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

                final pendingCount = allUsers
                    .where((u) => u.isVendor && u.isPending)
                    .length;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                      child: Row(
                        children: [
                          Text(
                            'Showing ${filtered.length} of ${allUsers.length}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64726B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          if (pendingCount > 0)
                            UfStatusPill(
                              label: '$pendingCount pending',
                              tone: UfTone.progress,
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('No matching accounts.'))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final user = filtered[index];
                                final isVendor = user.isVendor;
                                final isSuspended = user.isSuspended;

                                return InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            AdminAccountDetailScreen(
                                              uid: user.uid,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSuspended
                                            ? softRoseFg.withValues(alpha: 0.35)
                                            : borderColor,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: isVendor
                                              ? softAmberBg
                                              : softGreenBg,
                                          foregroundColor: isVendor
                                              ? softAmberFg
                                              : brandGreen,
                                          child: Text(
                                            _initials(user.name),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                user.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 14.5,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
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
                                                    label: switch (user
                                                        .approvalStatus) {
                                                      'pending' =>
                                                        'Pending Approval',
                                                      'approved' => 'Approved',
                                                      'rejected' => 'Rejected',
                                                      _ => user.approvalStatus,
                                                    },
                                                    tone: switch (user
                                                        .approvalStatus) {
                                                      'pending' =>
                                                        UfTone.progress,
                                                      'approved' =>
                                                        UfTone.positive,
                                                      'rejected' =>
                                                        UfTone.negative,
                                                      _ => UfTone.neutral,
                                                    },
                                                  ),
                                                  if (isSuspended)
                                                    const UfStatusPill(
                                                      label: 'Suspended',
                                                      tone: UfTone.negative,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: Color(0xFF8B9892),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

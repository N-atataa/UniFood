import 'package:material_ui/material_ui.dart';

import '../account_profile.dart';

import '../../models/outlet_model.dart';
import '../../services/admin_service.dart';
import '../../widgets/unifood_logo.dart';

class AdminOutletsScreen extends StatefulWidget {
  const AdminOutletsScreen({super.key, this.onHelp, this.profileTutorialKey});

  final VoidCallback? onHelp;
  final GlobalKey? profileTutorialKey;

  @override
  State<AdminOutletsScreen> createState() => _AdminOutletsScreenState();
}

class _AdminOutletsScreenState extends State<AdminOutletsScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<OutletModel>> _outletsStream;
  final Set<String> _busyIds = {};
  String _filter = 'all'; // 'all' | 'visible' | 'hidden'

  @override
  void initState() {
    super.initState();
    _outletsStream = _adminService.watchOutlets();
  }

  Future<void> _toggleVisibility(OutletModel outlet) async {
    if (_busyIds.contains(outlet.outletId)) return;

    setState(() => _busyIds.add(outlet.outletId));
    try {
      final nextVisible = !outlet.isVisible;
      await _adminService.setOutletVisibility(
        outletId: outlet.outletId,
        isVisible: nextVisible,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(nextVisible ? 'Outlet restored.' : 'Outlet hidden.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to update outlet: $e')));
    } finally {
      if (mounted) setState(() => _busyIds.remove(outlet.outletId));
    }
  }

  String _shortId(String id) {
    if (id.length <= 12) return id;
    return '${id.substring(0, 6)}...${id.substring(id.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFE5ECE7);
    const brandGreen = Color(0xFF1E5631);
    const softGreenBg = Color(0xFFE8F4EC);
    const softAmberBg = Color(0xFFFFF4D6);
    const softAmberFg = Color(0xFF8A5A00);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        actions: [
          AccountButton(key: widget.profileTutorialKey, onGuide: widget.onHelp),
        ],
        leading: const Padding(
          padding: EdgeInsets.all(8),
          child: UniFoodLogo(),
        ),
        title: const Text('Outlet Management'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderColor, height: 1),
        ),
      ),
      body: StreamBuilder<List<OutletModel>>(
        stream: _outletsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allOutlets = snapshot.data!;
          if (allOutlets.isEmpty) {
            return const Center(child: Text('No registered outlets found.'));
          }

          final visibleCount = allOutlets.where((o) => o.isVisible).length;
          final hiddenCount = allOutlets.length - visibleCount;

          final filtered = allOutlets.where((o) {
            if (_filter == 'visible') return o.isVisible;
            if (_filter == 'hidden') return !o.isVisible;
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _MiniStatPill(
                      label: 'Visible',
                      count: visibleCount,
                      dotColor: brandGreen,
                      borderColor: borderColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStatPill(
                      label: 'Hidden',
                      count: hiddenCount,
                      dotColor: softAmberFg,
                      borderColor: borderColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text('All (${allOutlets.length})'),
                    selected: _filter == 'all',
                    backgroundColor: Colors.white,
                    selectedColor: softGreenBg,
                    side: BorderSide(
                      color: _filter == 'all'
                          ? brandGreen.withValues(alpha: 0.35)
                          : borderColor,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _filter == 'all'
                          ? brandGreen
                          : const Color(0xFF4A5550),
                    ),
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                  ChoiceChip(
                    label: Text('Visible ($visibleCount)'),
                    selected: _filter == 'visible',
                    backgroundColor: Colors.white,
                    selectedColor: softGreenBg,
                    side: BorderSide(
                      color: _filter == 'visible'
                          ? brandGreen.withValues(alpha: 0.35)
                          : borderColor,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _filter == 'visible'
                          ? brandGreen
                          : const Color(0xFF4A5550),
                    ),
                    onSelected: (_) => setState(() => _filter = 'visible'),
                  ),
                  ChoiceChip(
                    label: Text('Hidden ($hiddenCount)'),
                    selected: _filter == 'hidden',
                    backgroundColor: Colors.white,
                    selectedColor: softAmberBg,
                    side: BorderSide(
                      color: _filter == 'hidden'
                          ? softAmberFg.withValues(alpha: 0.35)
                          : borderColor,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _filter == 'hidden'
                          ? softAmberFg
                          : const Color(0xFF4A5550),
                    ),
                    onSelected: (_) => setState(() => _filter = 'hidden'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: const Center(
                    child: Text('No outlets match this filter.'),
                  ),
                )
              else
                ...filtered.map((outlet) {
                  final isBusy = _busyIds.contains(outlet.outletId);
                  final isVisible = outlet.isVisible;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F8F6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.storefront,
                            color: isVisible ? brandGreen : softAmberFg,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      outlet.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15.5,
                                        color: Color(0xFF1A2420),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isVisible
                                          ? softGreenBg
                                          : softAmberBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isVisible ? 'Visible' : 'Hidden',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isVisible
                                            ? brandGreen
                                            : softAmberFg,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                outlet.address,
                                style: const TextStyle(
                                  color: Color(0xFF56635D),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Vendor: ${_shortId(outlet.vendorId)}',
                                style: const TextStyle(
                                  color: Color(0xFF7B8882),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        isBusy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : OutlinedButton(
                                onPressed: () => _toggleVisibility(outlet),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: isVisible
                                      ? softAmberFg
                                      : brandGreen,
                                  side: BorderSide(
                                    color: isVisible
                                        ? const Color(0xFFE6CFA0)
                                        : const Color(0xFFC4DEC9),
                                  ),
                                ),
                                child: Text(isVisible ? 'Hide' : 'Restore'),
                              ),
                      ],
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({
    required this.label,
    required this.count,
    required this.dotColor,
    required this.borderColor,
  });

  final String label;
  final int count;
  final Color dotColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF4A5550),
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            '$count',
            style: const TextStyle(
              color: Color(0xFF1A2420),
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../theme/unifood_theme.dart';

import '../account_profile.dart';

import '../../models/outlet_model.dart';
import '../../services/admin_service.dart';
import '../../widgets/unifood_logo.dart';
import '../../widgets/media_thumbnail.dart';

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
    const softAmberFg = Color(0xFF8A5A00);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Help: Quick Guide',
            icon: const Icon(Icons.help_outline),
            onPressed: widget.onHelp,
          ),
          AccountButton(key: widget.profileTutorialKey, onGuide: widget.onHelp),
        ],
        leadingWidth: 76,
        titleSpacing: 8,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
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
                      dotColor: UfColors.positiveText,
                      borderColor: borderColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStatPill(
                      label: 'Hidden',
                      count: hiddenCount,
                      dotColor: UfColors.neutralText,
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
                    selectedColor: UfColors.neutralBg,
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
                        MediaThumbnail(
                          path: outlet.imagePath,
                          width: 64,
                          height: 64,
                          fallbackIcon: Icons.storefront_outlined,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                outlet.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                  color: Color(0xFF1A2420),
                                ),
                              ),
                              const SizedBox(height: 4),
                              UfStatusPill(
                                label: isVisible ? 'Visible' : 'Hidden',
                                tone: isVisible
                                    ? UfTone.positive
                                    : UfTone.neutral,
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
                            : OutlinedButton.icon(
                                onPressed: () => _toggleVisibility(outlet),
                                icon: Icon(
                                  isVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 18,
                                ),
                                label: Text(isVisible ? 'Hide' : 'Restore'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: isVisible
                                      ? UfColors.destructiveAction
                                      : UfColors.positiveAction,
                                  side: BorderSide(
                                    color: isVisible
                                        ? UfColors.destructiveBorder
                                        : const Color(0xFF15803D),
                                  ),
                                  minimumSize: const Size(64, 32),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  visualDensity: VisualDensity.standard,
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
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

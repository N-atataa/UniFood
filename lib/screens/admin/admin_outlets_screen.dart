import 'package:material_ui/material_ui.dart';

import '../../models/outlet_model.dart';
import '../../services/admin_service.dart';

class AdminOutletsScreen extends StatefulWidget {
  const AdminOutletsScreen({super.key});

  @override
  State<AdminOutletsScreen> createState() => _AdminOutletsScreenState();
}

class _AdminOutletsScreenState extends State<AdminOutletsScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<OutletModel>> _outletsStream;
  final Set<String> _busyIds = {};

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outlet Management')),
      body: StreamBuilder<List<OutletModel>>(
        stream: _outletsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final outlets = snapshot.data!;
          if (outlets.isEmpty) {
            return const Center(child: Text('No registered outlets found.'));
          }

          return ListView.builder(
            itemCount: outlets.length,
            itemBuilder: (context, index) {
              final outlet = outlets[index];
              final isBusy = _busyIds.contains(outlet.outletId);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(outlet.name),
                  subtitle: Text(
                    '${outlet.address}\nVendor ID: ${outlet.vendorId} \u2022 ${outlet.isVisible ? 'Visible' : 'Hidden'}',
                  ),
                  isThreeLine: true,
                  trailing: TextButton(
                    onPressed: isBusy ? null : () => _toggleVisibility(outlet),
                    child: Text(outlet.isVisible ? 'Hide' : 'Restore'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

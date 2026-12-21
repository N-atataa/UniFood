import 'package:material_ui/material_ui.dart';

import '../../models/outlet_model.dart';
import '../../services/auth_service.dart';
import '../../services/outlet_service.dart';
import 'outlet_menu_screen.dart';

class HomeDiscoveryScreen extends StatefulWidget {
  const HomeDiscoveryScreen({super.key});

  @override
  State<HomeDiscoveryScreen> createState() => _HomeDiscoveryScreenState();
}

class _HomeDiscoveryScreenState extends State<HomeDiscoveryScreen> {
  final OutletService _outletService = OutletService();
  final AuthService _authService = AuthService();

  late final Stream<List<OutletModel>> _outletsStream;

  String _selectedStatus = 'All';
  String _searchQuery = '';
  bool _isLoggingOut = false;

  static const List<String> _statuses = ['All', 'Open', 'Closed'];

  @override
  void initState() {
    super.initState();
    _outletsStream = _outletService.watchVisibleOutlets();
  }

  List<OutletModel> _filterOutlets(List<OutletModel> outlets) {
    final query = _searchQuery.trim().toLowerCase();

    return outlets.where((outlet) {
      final matchesStatus =
          _selectedStatus == 'All' ||
          (_selectedStatus == 'Open' && outlet.isOpen) ||
          (_selectedStatus == 'Closed' && !outlet.isOpen);

      final matchesSearch =
          outlet.name.toLowerCase().contains(query) ||
          outlet.address.toLowerCase().contains(query) ||
          outlet.description.toLowerCase().contains(query);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Unable to log out.')));
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UniFood',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            Text(
              'UNIMAS Campus Cafeterias',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          const IconButton(
            tooltip: 'Order tracking — integration pending',
            icon: Icon(Icons.receipt_long_outlined),
            onPressed: null,
          ),
          const IconButton(
            tooltip: 'Cart — integration pending',
            icon: Icon(Icons.shopping_bag_outlined),
            onPressed: null,
          ),
          IconButton(
            tooltip: 'Log Out',
            icon: const Icon(Icons.logout),
            onPressed: _isLoggingOut ? null : _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Search cafeteria...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _statuses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = _statuses[index];

                return ChoiceChip(
                  label: Text(status),
                  selected: _selectedStatus == status,
                  onSelected: (_) {
                    setState(() => _selectedStatus = status);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<OutletModel>>(
              stream: _outletsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load outlets: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final outlets = _filterOutlets(snapshot.data!);

                if (outlets.isEmpty) {
                  return const Center(
                    child: Text('No matching outlets found.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: outlets.length,
                  itemBuilder: (context, index) {
                    final outlet = outlets[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: CircleAvatar(
                          radius: 26,
                          child: Text(
                            outlet.name.isNotEmpty
                                ? outlet.name[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        title: Text(
                          outlet.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${outlet.address}\n'
                            '${outlet.openingTime} – '
                            '${outlet.closingTime}',
                          ),
                        ),
                        trailing: Chip(
                          label: Text(
                            outlet.isOpen ? 'Open' : 'Closed',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  OutletMenuScreen(outletId: outlet.outletId),
                            ),
                          );
                        },
                      ),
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

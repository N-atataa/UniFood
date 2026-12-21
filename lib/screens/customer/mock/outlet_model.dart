class MenuItemModel {
  final String id;
  final String outletId;
  final String name;
  final String description;
  final double price;
  final String category;
  final bool isAvailable;

  const MenuItemModel({
    required this.id,
    required this.outletId,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    this.isAvailable = true,
  });
}

class OutletModel {
  final String id;
  final String name;
  final String location;
  final String category;
  final double rating;
  final int prepMinutes;
  final bool isOpen;
  final List<MenuItemModel> menuItems;

  const OutletModel({
    required this.id,
    required this.name,
    required this.location,
    required this.category,
    required this.rating,
    required this.prepMinutes,
    required this.isOpen,
    required this.menuItems,
  });
}

final List<OutletModel> sampleOutlets = [
  OutletModel(
    id: 'outlet-1',
    name: 'Pohonmas Cafeteria',
    location: 'Kolej Cempaka Area',
    category: 'Rice & Meals',
    rating: 4.7,
    prepMinutes: 12,
    isOpen: true,
    menuItems: [
      MenuItemModel(
        id: 'm-101',
        outletId: 'outlet-1',
        name: 'Ayam Penyet Set',
        description: 'Crispy fried chicken, fragrant rice, sambal, and soup.',
        price: 8.50,
        category: 'Rice & Meals',
      ),
      MenuItemModel(
        id: 'm-102',
        outletId: 'outlet-1',
        name: 'Nasi Goreng Kampung',
        description: 'Wok-fried rice with anchovies, egg, and kangkung.',
        price: 7.00,
        category: 'Rice & Meals',
      ),
    ],
  ),
  OutletModel(
    id: 'outlet-2',
    name: 'Noodle & Soup Corner',
    location: 'FCSHD Student Hub',
    category: 'Noodles & Soup',
    rating: 4.8,
    prepMinutes: 10,
    isOpen: true,
    menuItems: [
      MenuItemModel(
        id: 'm-201',
        outletId: 'outlet-2',
        name: 'Spicy Broth Noodle Bowl',
        description: 'Warm noodles in savoury broth with fishball and greens.',
        price: 7.50,
        category: 'Noodles & Soup',
      ),
      MenuItemModel(
        id: 'm-202',
        outletId: 'outlet-2',
        name: 'Iced Teh Tarik',
        description: 'Classic pulled milk tea served over ice.',
        price: 3.00,
        category: 'Drinks',
      ),
    ],
  ),
];

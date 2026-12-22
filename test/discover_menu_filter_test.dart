import 'package:flutter_test/flutter_test.dart';
import 'package:unifood/models/menu_item_model.dart';
import 'package:unifood/screens/customer/home_discovery_screen.dart';

void main() {
  test('preview limit does not hide full-menu search or category matches', () {
    final menu = List.generate(
      6,
      (i) => MenuItemModel(
        menuItemId: '$i',
        outletId: 'o',
        name: 'Dish $i',
        description: '',
        category: i == 0 ? 'Soup' : ' Rice ',
        isAvailable: i != 5,
        priceSen: 100,
        imagePath: '',
      ),
    );
    List<MenuItemModel> results(String? category, String query) =>
        discoverMenuItems(
          menu,
          category: category,
          query: query,
          outletText: 'Campus Cafe',
        );
    expect(results(null, ''), hasLength(3));
    expect(results('rice', ''), hasLength(4));
    expect(results('rice', 'dish 4').single.menuItemId, '4');
    expect(results('soup', 'dish 4'), isEmpty);
    expect(results('rice', 'cafe'), hasLength(5));
    expect(results(null, 'dish 5').single.isAvailable, isFalse);
  });
}

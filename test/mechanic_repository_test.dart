import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/mechanics/data/mechanic_model.dart';
import 'package:king_auto/features/mechanics/data/mechanic_repository.dart';

void main() {
  final repository = MechanicRepository();
  final mechanics = [
    const MechanicModel(id: 'a', name: 'Maslak Servis', categories: ['Bakım'], rating: 4.8, reviewCount: 20, isOpen: true),
    const MechanicModel(id: 'b', name: 'Kadıköy Lastik', categories: ['Lastik'], rating: 4.2, reviewCount: 50, isOpen: false),
  ];

  test('arama ve açık servis filtresi uygulanır', () {
    final result = repository.filterAndSort(mechanics, query: 'maslak', openOnly: true);
    expect(result.map((item) => item.id), ['a']);
  });

  test('varsayılan sıralama yüksek puanı öne alır', () {
    final result = repository.filterAndSort(mechanics);
    expect(result.first.id, 'a');
  });

  test('kategori ve minimum puan birlikte uygulanır', () {
    final result = repository.filterAndSort(mechanics, category: 'Lastik', minimumRating: 4.5);
    expect(result, isEmpty);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/models/pathway.dart';

void main() {
  test('isPathwayUnlocked is false when Unit 8 review has never been attempted', () {
    expect(isPathwayUnlocked(null), isFalse);
  });

  test('isPathwayUnlocked is false when Unit 8 review has been attempted but not passed', () {
    expect(isPathwayUnlocked(false), isFalse);
  });

  test('isPathwayUnlocked is true once Unit 8 review has been passed', () {
    expect(isPathwayUnlocked(true), isTrue);
  });
}

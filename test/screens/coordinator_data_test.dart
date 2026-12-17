import 'package:flutter_test/flutter_test.dart';

import 'package:zakovat_club/screens/dashboard/coordinator_data.dart';

void main() {
  test('plural says "1 team" but "0 teams" and "3 teams"', () {
    expect(plural(1, 'team'), '1 team');
    expect(plural(0, 'team'), '0 teams');
    expect(plural(3, 'team'), '3 teams');
    expect(plural(2, 'person', 'people'), '2 people');
  });
}

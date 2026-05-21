import 'package:flutter_test/flutter_test.dart';
import 'package:parking_finder/main.dart';

void main() {
  testWidgets('Parking Finder app loads', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ParkingFinderApp());

    // Verify that the app title appears
    expect(find.text('Campus Parking Finder'), findsOneWidget);
  });
}

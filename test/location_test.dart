import 'package:flutter_test/flutter_test.dart';
import 'package:food_flow/services/location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('addressFromLatLng falls back to "lat, lng" (4 dp) when geocoder is unavailable', () async {
    // No geocoding plugin is registered in the test sandbox, so the service
    // must catch the failure and return coordinates instead of throwing.
    final service = LocationService();
    final address = await service.addressFromLatLng(56.1234, 40.5678);
    expect(address, '56.1234, 40.5678');
  });
}

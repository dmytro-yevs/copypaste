import 'package:copypaste_flutter/features/devices/device_presentation.dart';
import 'package:copypaste_flutter/features/devices/devices_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows 11 is not shown as version 10', () {
    String label(String version) => DevicePresentation.osLabel(
      DeviceProfile(
        displayName: 'PC',
        platform: DevicePlatform.windows,
        deviceClass: DeviceClass.desktop,
        osName: 'Windows',
        osVersion: version,
        provenance: DeviceObservationProvenance.values.first,
        trust: DeviceObservationTrust.values.first,
        observedAt: DateTime(2026),
      ),
    );

    expect(label('10.0.26300'), 'Windows 11 (26300)');
    expect(label('10.0.19045'), 'Windows 10 (19045)');
  });
}

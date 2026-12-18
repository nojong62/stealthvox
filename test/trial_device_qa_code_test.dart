import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/trial_device_qa_code.dart';

void main() {
  test('only a deliberate QA build and duplicate device can expose a code', () {
    const id = '0123456789abcdef';
    expect(trialDeviceQaCode(id, deviceUsed: true, enabled: false), isNull);
    expect(trialDeviceQaCode(id, deviceUsed: false, enabled: true), isNull);
    expect(trialDeviceQaCode(null, deviceUsed: true, enabled: true), isNull);
    expect(
        trialDeviceQaCode('invalid!', deviceUsed: true, enabled: true), isNull);
    expect(trialDeviceQaCode(' $id ', deviceUsed: true, enabled: true),
        '9f9f5111f7b27a781f1f');
  });
}

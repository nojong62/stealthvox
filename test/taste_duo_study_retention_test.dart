import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/taste_trial.dart';

void main() {
  test('Duo Study Room expires exactly 72 hours after call end', () {
    final ended = DateTime.utc(2026, 12, 18, 7);
    final at = Timestamp.fromDate(ended);
    expect(TasteTrial.canOpenDuoStudy(at, ended), isTrue);
    expect(TasteTrial.canOpenDuoStudy(at,
        ended.add(const Duration(hours: 72)).subtract(const Duration(milliseconds: 1))), isTrue);
    expect(TasteTrial.canOpenDuoStudy(at, ended.add(const Duration(hours: 72))), isFalse);
    expect(TasteTrial.canOpenDuoStudy(null, ended), isFalse);
  });
}

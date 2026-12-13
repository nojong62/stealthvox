import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';

void main() {
  final now = DateTime(2027, 1, 2, 10);
  Map<String, dynamic> scheduled(int startsIn, int endsIn) => {
        'active': true,
        'state': 'active',
        'pushStartsAt': Timestamp.fromDate(now.add(Duration(hours: startsIn))),
        'pushUntil': Timestamp.fromDate(now.add(Duration(hours: endsIn))),
        'createdAt':
            Timestamp.fromDate(now.subtract(Duration(hours: 24 - startsIn))),
      };

  test('available first, then earliest start regardless of posting order', () {
    final immediate = <String, dynamic>{
      'active': true,
      'discoverable': true,
      'pushUntil': Timestamp.fromDate(now.add(const Duration(hours: 1))),
    };
    final earlier = scheduled(2, 3);
    final tomorrow = scheduled(24, 25);
    final unavailable = <String, dynamic>{
      'active': true,
      'discoverable': false
    };
    final order = [tomorrow, unavailable, immediate, earlier]
      ..sort((a, b) => duoBoardComparePostsByAvailability(a, b, 'a', 'b', now));
    expect(order, [immediate, earlier, tomorrow, unavailable]);
  });

  test('scheduled post automatically moves above a later reservation at start',
      () {
    final later = scheduled(24, 26);
    final earlier = scheduled(2, 3);
    final openEnded = <String, dynamic>{'active': true, 'discoverable': true};
    final before = now.add(const Duration(hours: 1));
    final boundary = now.add(const Duration(hours: 2));
    int compare(
            Map<String, dynamic> a, Map<String, dynamic> b, DateTime clock) =>
        duoBoardComparePostsByAvailability(a, b, 'a', 'b', clock);
    expect(compare(openEnded, earlier, before), lessThan(0));
    expect(compare(earlier, openEnded, boundary), lessThan(0));
    expect(compare(earlier, later, boundary), lessThan(0));
  });

  test('among available posts, earliest end comes first; paused stays below',
      () {
    final short = scheduled(-1, 1);
    final long = scheduled(-1, 3);
    final paused = scheduled(1, 2)..['ownerPaused'] = true;
    final upcoming = scheduled(2, 3);
    final order = [paused, long, upcoming, short]
      ..sort((a, b) => duoBoardComparePostsByAvailability(a, b, 'a', 'b', now));
    expect(order, [short, long, upcoming, paused]);
  });

  test('reservation visibility uses one rule for every account type', () {
    final start = DateTime(2027, 1, 2, 10);
    final end = start.add(const Duration(hours: 1));
    for (final membership in [true, false, null]) {
      final post = <String, dynamic>{
        'ownerIsMember': membership,
        'active': true,
        'state': 'active',
        'pushStartsAt': Timestamp.fromDate(start),
        'pushUntil': Timestamp.fromDate(end),
      };
      bool visible(DateTime now, {bool mine = false}) =>
          duoBoardPostIsVisible(post,
              mine: mine, now: now, showInactivePosts: true);
      expect(visible(start.subtract(const Duration(seconds: 1))), isTrue);
      expect(visible(start), isTrue);
      expect(visible(end), isFalse);
      expect(visible(end, mine: true), isFalse);
      post['state'] = 'reserved';
      expect(visible(start), isFalse);
      post['state'] = 'active';
      post['noResponseHiddenAt'] = Timestamp.fromDate(start);
      expect(visible(start), isFalse);
    }
  });
}

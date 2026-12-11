'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const {validatePushSchedule, canRequestPost, windowIsOpen} = require('../duo_push_window');
const stamp = millis => ({toMillis: () => millis});
const base = {active: true, state: 'active', discoverable: false};
const scheduled = {...base, pushStartsAt: stamp(200), pushUntil: stamp(400)};

test('future scheduled post opens and closes by server time without waiting for a sweep', () => {
  assert.equal(canRequestPost(scheduled, true, 199), false);
  assert.equal(canRequestPost(scheduled, false, 200), true);
  assert.equal(canRequestPost(scheduled, false, 399), true);
  assert.equal(canRequestPost(scheduled, true, 400), false);
});

test('paused, inactive and reserved invitations are never requestable', () => {
  for (const extra of [{ownerPaused: true}, {active: false}, {state: 'reserved'}]) {
    assert.equal(canRequestPost({...scheduled, ...extra}, true, 300), false);
  }
});

test('immediate mode retains foreground and push-window behavior', () => {
  const immediate = {...base, discoverable: true, pushUntil: stamp(400)};
  assert.equal(canRequestPost(immediate, false, 399), true);
  assert.equal(canRequestPost(immediate, false, 400), false);
  assert.equal(canRequestPost(immediate, true, 400), true);
  assert.equal(windowIsOpen(base, 0), false);
});

test('rejects malformed, partial, expired, inverted and oversized schedules', () => {
  const date = (start, end) => ({pushStartsAtMillis: start, pushEndsAtMillis: end});
  assert.equal(validatePushSchedule({}, 100), null);
  assert.deepEqual(validatePushSchedule(date(200, 400), 100), {start: 200, end: 400});
  for (const payload of [date(80, 100), date(200, 200), date(200, 100),
    date(200, undefined), date(200, 9e8), date(3e9, 3e9 + 1000), date('200', 400)]) {
    assert.throws(() => validatePushSchedule(payload, 100), RangeError);
  }
});
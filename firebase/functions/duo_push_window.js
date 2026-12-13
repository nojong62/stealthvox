'use strict';

const DAY = 24 * 60 * 60 * 1000;

function validatePushSchedule(data, now) {
  const {pushStartsAtMillis: start, pushEndsAtMillis: end} = data ?? {};
  if (start === undefined && end === undefined) return null;
  if (!Number.isSafeInteger(start) || !Number.isSafeInteger(end) ||
      start < now || start > now + 30 * DAY || end <= start || end - start > DAY) {
    throw new RangeError('invalid push schedule');
  }
  return {start, end};
}

function millis(stamp) {
  return typeof stamp?.toMillis === 'function' ? stamp.toMillis() : null;
}

function windowIsOpen(data, now) {
  const start = millis(data?.pushStartsAt);
  const end = millis(data?.pushUntil);
  return end != null && now < end && (start == null || start <= now);
}

function canRequestPost(data, foreground, now) {
  if (!data || data.active !== true || data.ownerPaused === true ||
      data.state === 'reserved') return false;
  if (data.pushStartsAt != null) return windowIsOpen(data, now);
  return data.discoverable === true && (foreground || windowIsOpen(data, now));
}

module.exports = {validatePushSchedule, windowIsOpen, canRequestPost, millis};
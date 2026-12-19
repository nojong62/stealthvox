import 'dart:convert';

import 'package:crypto/crypto.dart';

const trialDeviceQaEnabled = bool.fromEnvironment('TRIAL_DEVICE_QA');

/// Only used in an explicitly built, internal QA artifact. Never show the raw ID.
String? trialDeviceQaCode(String? deviceId,
    {required bool deviceUsed, bool enabled = trialDeviceQaEnabled}) {
  if (!enabled || !deviceUsed || deviceId == null) return null;
  final value = deviceId.trim();
  if (!RegExp(r'^[A-Za-z0-9_-]{8,128}$').hasMatch(value)) return null;
  return sha256.convert(utf8.encode(value)).toString().substring(0, 20);
}

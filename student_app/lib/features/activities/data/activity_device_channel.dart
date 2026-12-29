/// Android Keystore bridge: app-scoped hardware id, EC P-256 signing key and
/// the hardware-backed vault cipher. Other platforms report unsupported rather
/// than pretending to prove a phone.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/activity_device.dart';

class ActivityMethodChannelDevice implements ActivityDevice {
  const ActivityMethodChannelDevice({
    MethodChannel channel = const MethodChannel('bakir/activity_device'),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<ActivityDeviceIdentity> identity() async {
    try {
      final Map<String, Object?>? map = await _channel
          .invokeMapMethod<String, Object?>('identity');
      if (map == null) throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
      final String hardware = map['hardware'] is String
          ? map['hardware'] as String
          : '';
      final String publicKey = map['public_key'] is String
          ? map['public_key'] as String
          : '';
      if (hardware.isEmpty || publicKey.isEmpty) {
        throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
      }
      return ActivityDeviceIdentity(
        hardware: hardware,
        publicKeyDer: publicKey,
        label: map['label'] is String ? map['label'] as String : 'Android phone',
        platform: map['platform'] is String ? map['platform'] as String : 'android',
      );
    } on MissingPluginException {
      throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
    } on PlatformException catch (error) {
      throw ActivityDeviceException(error.code);
    }
  }

  @override
  Future<String> sign(String message) async {
    try {
      final String? signature = await _channel.invokeMethod<String>('sign', <String, Object?>{
        'message': message,
      });
      if (signature == null || signature.isEmpty) {
        throw const ActivityDeviceException('DEVICE_PROOF_INVALID');
      }
      return signature;
    } on MissingPluginException {
      throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
    } on PlatformException catch (error) {
      throw ActivityDeviceException(error.code);
    }
  }

  /// AES-256-GCM with a Keystore key. Returns base64(iv || ciphertext).
  Future<String> sealBytes(List<int> plain) async {
    try {
      final String? sealed = await _channel.invokeMethod<String>('encrypt', <String, Object?>{
        'plain': base64Encode(plain),
      });
      if (sealed == null || sealed.isEmpty) {
        throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
      }
      return sealed;
    } on MissingPluginException {
      throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
    } on PlatformException catch (error) {
      throw ActivityDeviceException(error.code);
    }
  }

  Future<List<int>> openBytes(String sealed) async {
    try {
      final String? plain = await _channel.invokeMethod<String>('decrypt', <String, Object?>{
        'sealed': sealed,
      });
      if (plain == null) throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
      return base64Decode(plain);
    } on MissingPluginException {
      throw const ActivityDeviceException('DEVICE_UNSUPPORTED');
    } on PlatformException catch (error) {
      throw ActivityDeviceException(error.code);
    }
  }
}

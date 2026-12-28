// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/services.dart';

/// Reads the ad requests the IMA SDK sent, including what the SDK added to the
/// ad tag.
///
/// For debugging only. The SDK has no API for this: it sends its requests from
/// a web view of its own, and this reads them from there. An SDK update can
/// therefore make [readRequests] return nothing.
abstract final class AdRequestInspector {
  static const MethodChannel _channel = MethodChannel(
    'interactive_media_ads.packages.flutter.dev/ad_request_inspector',
  );

  /// Must complete before the ads loader is created. Until it is called,
  /// nothing is hooked or kept.
  static Future<void> enable() => _channel.invokeMethod<void>('enable');

  /// The ad request URLs of the most recent ads loader, oldest first.
  ///
  /// Empty if there are none. A request is only listed once it was answered.
  static Future<List<String>> readRequests() async =>
      await _channel.invokeListMethod<String>('readRequests') ?? const <String>[];
}

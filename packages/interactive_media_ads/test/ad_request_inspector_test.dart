// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interactive_media_ads/interactive_media_ads.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('interactive_media_ads.packages.flutter.dev/ad_request_inspector');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('enable reaches the platform', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call.method);
      return null;
    });

    await AdRequestInspector.enable();

    expect(calls, <String>['enable']);
  });

  test('readRequests returns the URLs', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => <Object?>['https://a', 'https://b']);

    expect(await AdRequestInspector.readRequests(), <String>['https://a', 'https://b']);
  });

  test('readRequests is empty when the platform has nothing', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => null);

    expect(await AdRequestInspector.readRequests(), isEmpty);
  });
}

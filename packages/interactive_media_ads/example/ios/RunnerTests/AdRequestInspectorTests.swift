// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import Flutter
import WebKit
import XCTest

@testable import interactive_media_ads

final class AdRequestInspectorTests: XCTestCase {
  func testOnlyThePageOfTheImaSdkIsInspected() {
    XCTAssertTrue(
      AdRequestInspector.isImaPage(
        URL(string: "https://imasdk.googleapis.com/native/sdkloader/native_sdk_v3.html")))
    XCTAssertFalse(AdRequestInspector.isImaPage(URL(string: "https://example.com/")))
    XCTAssertFalse(AdRequestInspector.isImaPage(nil))
  }

  func testWebViewsStillLoadOnceEnabled() {
    let messenger = TestInspectorMessenger()
    AdRequestInspector.register(with: messenger)
    messenger.invoke("enable")
    let webView = WKWebView()

    let navigation = webView.load(URLRequest(url: URL(string: "https://example.com/")!))

    XCTAssertNotNil(navigation)
    XCTAssertEqual(webView.url?.host, "example.com")
  }
}

private final class TestInspectorMessenger: NSObject, FlutterBinaryMessenger {
  private var handler: FlutterBinaryMessageHandler?

  func invoke(_ method: String) {
    let call = FlutterMethodCall(methodName: method, arguments: nil)
    handler?(FlutterStandardMethodCodec.sharedInstance().encode(call)) { _ in }
  }

  func send(onChannel channel: String, message: Data?) {}

  func send(
    onChannel channel: String, message: Data?, binaryReply callback: FlutterBinaryReply? = nil
  ) {}

  func setMessageHandlerOnChannel(
    _ channel: String, binaryMessageHandler handler: FlutterBinaryMessageHandler? = nil
  ) -> FlutterBinaryMessengerConnection {
    self.handler = handler
    return 0
  }

  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}

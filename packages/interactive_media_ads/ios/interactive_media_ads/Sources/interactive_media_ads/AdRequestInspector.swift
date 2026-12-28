// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import Flutter
import ObjectiveC
import WebKit

/// Reads the ad requests the IMA SDK sent, for debugging.
///
/// The SDK sends them from a web view that is only in the view hierarchy while an ad plays, so it is
/// noted when it loads the SDK's page instead.
enum AdRequestInspector {
  static let channelName = "interactive_media_ads.packages.flutter.dev/ad_request_inspector"

  private static let readRequestsScript = """
    performance.getEntriesByType('resource').map(e => e.name)
      .filter(url => url.includes('/gampad/ads'))
    """

  private static weak var webView: WKWebView?

  /// Swaps the implementations on first use, and only then.
  private static let hookPageLoads: Void = {
    guard
      let original = class_getInstanceMethod(
        WKWebView.self, #selector(WKWebView.load(_:) as (WKWebView) -> (URLRequest) -> WKNavigation?)),
      let replacement = class_getInstanceMethod(
        WKWebView.self, #selector(WKWebView.adRequestInspector_load(_:)))
    else { return }
    method_exchangeImplementations(original, replacement)
  }()

  static func register(with messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "enable":
          _ = hookPageLoads
          result(nil)
        case "readRequests":
          readRequests(completion: result)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  static func isImaPage(_ url: URL?) -> Bool {
    url?.host == "imasdk.googleapis.com"
  }

  fileprivate static func willLoad(_ request: URLRequest, in webView: WKWebView) {
    if isImaPage(request.url) { self.webView = webView }
  }

  private static func readRequests(completion: @escaping ([String]) -> Void) {
    guard let webView else {
      completion([])
      return
    }
    webView.evaluateJavaScript(readRequestsScript) { urls, _ in
      completion(urls as? [String] ?? [])
    }
  }
}

extension WKWebView {
  @objc fileprivate func adRequestInspector_load(_ request: URLRequest) -> WKNavigation? {
    AdRequestInspector.willLoad(request, in: self)
    // The implementations are swapped, so this calls the original.
    return adRequestInspector_load(request)
  }
}

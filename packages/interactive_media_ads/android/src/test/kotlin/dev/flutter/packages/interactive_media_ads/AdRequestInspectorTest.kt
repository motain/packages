// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

package dev.flutter.packages.interactive_media_ads

import android.webkit.WebView
import kotlin.test.Test
import kotlin.test.assertNull
import kotlin.test.assertSame
import org.mockito.kotlin.mock

class AdRequestInspectorTest {
  private open class Base(private val hidden: Any?)

  private class Loader(hidden: Any?) : Base(hidden)

  private class Node(var next: Any?)

  @Test
  fun findWebViewLooksThroughInheritedFieldsAndCollections() {
    val webView = mock<WebView>()

    val found = AdRequestInspector.findWebView(Loader(listOf(mapOf("key" to Node(webView)))))

    assertSame(webView, found)
  }

  @Test
  fun findWebViewStopsOnCycles() {
    val node = Node(null)
    node.next = node

    assertNull(AdRequestInspector.findWebView(node))
  }
}

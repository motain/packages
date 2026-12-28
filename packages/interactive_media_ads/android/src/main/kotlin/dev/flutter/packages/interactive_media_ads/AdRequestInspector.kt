// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

package dev.flutter.packages.interactive_media_ads

import android.content.Context
import android.view.View
import android.webkit.WebView
import com.google.ads.interactivemedia.v3.api.AdsLoader
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference
import java.lang.reflect.Modifier
import java.util.Collections
import java.util.IdentityHashMap
import org.json.JSONArray
import org.json.JSONException

/**
 * Reads the ad requests the IMA SDK sent, for debugging.
 *
 * <p>The SDK sends them from a web view that it never adds to a window, so the only way to that web
 * view is through the fields of the [AdsLoader].
 */
internal object AdRequestInspector : MethodChannel.MethodCallHandler {
  const val CHANNEL_NAME = "interactive_media_ads.packages.flutter.dev/ad_request_inspector"

  private const val READ_REQUESTS_SCRIPT =
      "performance.getEntriesByType('resource').map(e => e.name)" +
          ".filter(url => url.includes('/gampad/ads'))"

  /** Far above what the SDK needs, so that a changed SDK cannot make the search run away. */
  private const val MAX_SEARCHED_OBJECTS = 5000

  private var isEnabled = false
  private var adsLoader: WeakReference<AdsLoader>? = null

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "enable" -> {
        isEnabled = true
        result.success(null)
      }
      "readRequests" -> readRequests(result)
      else -> result.notImplemented()
    }
  }

  fun onRequestAds(loader: AdsLoader) {
    if (isEnabled) adsLoader = WeakReference(loader)
  }

  private fun readRequests(result: MethodChannel.Result) {
    val webView = adsLoader?.get()?.let(::findWebView)
    if (webView == null) {
      result.success(emptyList<String>())
      return
    }
    webView.evaluateJavascript(READ_REQUESTS_SCRIPT) { json -> result.success(parseUrls(json)) }
  }

  internal fun parseUrls(json: String?): List<String> =
      try {
        val urls = JSONArray(json ?: "[]")
        List(urls.length()) { urls.getString(it) }
      } catch (_: JSONException) {
        emptyList()
      }

  /** Goes by type and not by name, because the SDK's names are obfuscated. */
  internal fun findWebView(root: Any): WebView? {
    val seen = Collections.newSetFromMap(IdentityHashMap<Any, Boolean>())
    val queue = ArrayDeque(listOf(root))
    while (queue.isNotEmpty() && seen.size < MAX_SEARCHED_OBJECTS) {
      val current = queue.removeFirst()
      if (!seen.add(current)) continue
      when {
        current is WebView -> return current
        current is View || current is Context -> continue
        current is Map<*, *> -> queue.addAll(current.values.toList().filterNotNull())
        current is Collection<*> -> queue.addAll(current.toList().filterNotNull())
        !isPlatformClass(current.javaClass) -> queue.addAll(fieldValues(current))
      }
    }
    return null
  }

  private fun fieldValues(instance: Any): List<Any> =
      generateSequence<Class<*>>(instance.javaClass) { it.superclass }
          .takeWhile { !isPlatformClass(it) }
          .flatMap { it.declaredFields.asSequence() }
          .filter { !Modifier.isStatic(it.modifiers) && !it.type.isPrimitive }
          .mapNotNull { field ->
            runCatching {
                  field.isAccessible = true
                  field.get(instance)
                }
                .getOrNull()
          }
          .toList()

  private fun isPlatformClass(type: Class<*>): Boolean =
      type.isArray || type.name.startsWith("java.") || type.name.startsWith("android.")
}

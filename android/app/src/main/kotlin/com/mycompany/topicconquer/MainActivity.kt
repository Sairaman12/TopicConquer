package com.mycompany.topicconquer

import android.view.LayoutInflater
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    GoogleMobileAdsPlugin.registerNativeAdFactory(
      flutterEngine,
      "tm_native_factory",
      TMNativeAdFactory(layoutInflater)
    )
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "tm_native_factory")
    super.cleanUpFlutterEngine(flutterEngine)
  }
}

private class TMNativeAdFactory(private val inflater: LayoutInflater) : GoogleMobileAdsPlugin.NativeAdFactory {
  override fun createNativeAd(nativeAd: NativeAd, customOptions: MutableMap<String, Any>?): NativeAdView {
    val adView = inflater.inflate(R.layout.tm_native_ad, null) as NativeAdView

    // Headline
    val headlineView = adView.findViewById<android.widget.TextView>(R.id.ad_headline)
    headlineView.text = nativeAd.headline
    adView.headlineView = headlineView

    // Body (optional)
    val bodyView = adView.findViewById<android.widget.TextView>(R.id.ad_body)
    if (nativeAd.body == null) {
      bodyView.visibility = android.view.View.GONE
    } else {
      bodyView.visibility = android.view.View.VISIBLE
      bodyView.text = nativeAd.body
      adView.bodyView = bodyView
    }

    // Call to action (optional)
    val ctaView = adView.findViewById<android.widget.Button>(R.id.ad_cta)
    if (nativeAd.callToAction == null) {
      ctaView.visibility = android.view.View.GONE
    } else {
      ctaView.visibility = android.view.View.VISIBLE
      ctaView.text = nativeAd.callToAction
      adView.callToActionView = ctaView
    }

    // Icon (optional)
    val iconView = adView.findViewById<android.widget.ImageView>(R.id.ad_app_icon)
    if (nativeAd.icon == null) {
      iconView.visibility = android.view.View.GONE
    } else {
      iconView.visibility = android.view.View.VISIBLE
      iconView.setImageDrawable(nativeAd.icon!!.drawable)
      adView.iconView = iconView
    }

    adView.setNativeAd(nativeAd)
    return adView
  }
}

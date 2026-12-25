package com.nanogram3d.app

import android.app.Activity
import android.util.Base64
import com.android.billingclient.api.*
import com.android.billingclient.api.BillingClient.BillingResponseCode as Code
import io.flutter.plugin.common.MethodChannel
import java.security.KeyFactory
import java.security.Signature
import java.security.spec.X509EncodedKeySpec

/** Non-consumable, single buy option products. Never trust product IDs from a payment callback alone. */
internal class PlayShop(private val activity: Activity, private val channel: MethodChannel) {
    private val allowedIds = setOf("studio_aurora", "studio_sunset", "studio_cosmos",
        "studio_reef", "studio_forest", "studio_volcano",
        "bench_carbon", "bench_copper", "bench_jade",
        "clock_neon", "clock_gold", "clock_ice", "premium_unlock",
        "hex_fortress", "hex_falcon", "hex_pagoda", "hex_observatory",
        "badge_crown", "badge_phoenix", "badge_knight", "badge_panda", "buddy_robot", "buddy_cat", "buddy_owl", "buddy_dragon", "relic_lantern", "relic_ship", "relic_crystal", "relic_planet")
    private val key = runCatching {
        val raw = activity.getString(R.string.play_license_key).trim()
        if (raw.isEmpty()) return@runCatching null
        val bytes = Base64.decode(raw, Base64.DEFAULT)
        KeyFactory.getInstance("RSA").generatePublic(X509EncodedKeySpec(bytes))
    }.getOrNull()
    private var closed = false
    private var connecting = false
    private val waiting = mutableListOf<(Boolean) -> Unit>()
    private val client = BillingClient.newBuilder(activity)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .setListener { result, _ ->
            // Re-query authoritative inventory for purchases, deferred payments and already-owned items.
            activity.runOnUiThread {
                if (!closed) channel.invokeMethod("updated", status(result))
            }
        }.build()

    init {
        channel.setMethodCallHandler { call, reply ->
            val ids = call.argument<List<String>>("ids").orEmpty().distinct()
            if (key == null || ids.isEmpty()) {
                reply.error("not_configured", null, null)
            } else if (!ids.all { it in allowedIds }) {
                reply.error("unavailable", null, null)
            } else connect { ready ->
                if (!ready) reply.error("offline", null, null)
                else when (call.method) {
                    "restore" -> restore(ids.toSet(), reply)
                    "prices" -> products(ids, null, reply)
                    "buy" -> products(ids, call.argument<String>("price") ?: "", reply)
                    else -> reply.notImplemented()
                }
            }
        }
    }

    private fun status(result: BillingResult) = when (result.responseCode) {
        Code.OK -> "ok"
        Code.USER_CANCELED -> "cancelled"
        Code.ITEM_ALREADY_OWNED -> "owned"
        Code.ITEM_UNAVAILABLE -> "unavailable"
        else -> "error"
    }

    private fun connect(next: (Boolean) -> Unit) {
        if (client.isReady) return next(true)
        waiting.add(next)
        if (connecting) return
        connecting = true
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) = finish(result.responseCode == Code.OK)
            override fun onBillingServiceDisconnected() = finish(false)
            private fun finish(ready: Boolean) {
                activity.runOnUiThread {
                    connecting = false
                    val calls = waiting.toList()
                    waiting.clear()
                    calls.forEach { it(ready) }
                }
            }
        })
    }

    private fun products(ids: List<String>, expectedPrice: String?, reply: MethodChannel.Result) {
        val params = QueryProductDetailsParams.newBuilder().setProductList(ids.map {
            QueryProductDetailsParams.Product.newBuilder().setProductId(it)
                .setProductType(BillingClient.ProductType.INAPP).build()
        }).build()
        client.queryProductDetailsAsync(params) { result, response ->
            if (result.responseCode != Code.OK) {
                reply.error(status(result), null, null)
                return@queryProductDetailsAsync
            }
            val items = response.productDetailsList
            if (expectedPrice == null) {
                reply.success(items.mapNotNull { item ->
                    item.oneTimePurchaseOfferDetails?.let { item.productId to it.formattedPrice }
                }.toMap())
                return@queryProductDetailsAsync
            }
            // Query immediately before launching. A stale displayed price requires reconfirmation.
            val item = items.singleOrNull { it.productId == ids.singleOrNull() }
            val offer = item?.oneTimePurchaseOfferDetails
            if (item == null || offer == null || offer.formattedPrice != expectedPrice) {
                reply.error("unavailable", null, null)
                return@queryProductDetailsAsync
            }
            activity.runOnUiThread {
                if (closed || activity.isFinishing) return@runOnUiThread
                val product = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(item)
                offer.offerToken?.let { if (it.isNotEmpty()) product.setOfferToken(it) }
                val flow = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(product.build())).build()
                reply.success(status(client.launchBillingFlow(activity, flow)))
            }
        }
    }

    private fun valid(purchase: Purchase): Boolean = runCatching {
        purchase.packageName == activity.packageName && purchase.purchaseToken.isNotBlank() &&
            Signature.getInstance("SHA1withRSA").run {
                initVerify(requireNotNull(key))
                update(purchase.originalJson.toByteArray(Charsets.UTF_8))
                verify(Base64.decode(purchase.signature, Base64.DEFAULT))
            }
    }.getOrDefault(false)

    private fun restore(ids: Set<String>, reply: MethodChannel.Result) {
        val params = QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()
        client.queryPurchasesAsync(params) { result, purchases ->
            if (result.responseCode != Code.OK) {
                reply.error(status(result), null, null)
                return@queryPurchasesAsync
            }
            val owned = mutableSetOf<String>()
            val pending = mutableSetOf<String>()
            val queue = purchases.filter { p -> p.products.any { it in ids } }.iterator()
            fun next() {
                if (!queue.hasNext()) {
                    reply.success(mapOf("owned" to owned.toList(), "pending" to pending.toList()))
                    return
                }
                val p = queue.next()
                val products = p.products.intersect(ids)
                when {
                    p.purchaseState == Purchase.PurchaseState.PENDING -> {
                        pending.addAll(products)
                        next()
                    }
                    p.purchaseState != Purchase.PurchaseState.PURCHASED -> next()
                    !valid(p) -> reply.error("verification", null, null)
                    p.isAcknowledged -> {
                        owned.addAll(products)
                        next()
                    }
                    else -> {
                        val ack = AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.purchaseToken).build()
                        client.acknowledgePurchase(ack) { response ->
                            if (response.responseCode == Code.OK) {
                                owned.addAll(products)
                                next()
                            } else reply.error("retry", null, null)
                        }
                    }
                }
            }
            next()
        }
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        client.endConnection()
    }
}

package com.devlens.demo.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.devlens.android.DevLensAndroid
import com.devlens.android.logging.DevLensLogLevel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import okhttp3.OkHttpClient
import okhttp3.Request

@Composable
fun TimelineDemoScreen() {
    val scope = rememberCoroutineScope()
    val client = remember {
        OkHttpClient.Builder()
            .addInterceptor(DevLensAndroid.okHttpInterceptor())
            .build()
    }

    Column(
        modifier = Modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Text("Timeline Demo", style = androidx.compose.material3.MaterialTheme.typography.titleMedium)
        Text("Runs a simulated checkout flow with correlated logs and network events.",
            style = androidx.compose.material3.MaterialTheme.typography.bodySmall)

        Button(onClick = {
            scope.launch(Dispatchers.IO) {
                val corrId = "checkout-${System.currentTimeMillis()}"
                DevLensAndroid.withCorrelation(corrId) {
                    DevLensAndroid.log(DevLensLogLevel.INFO, "Checkout", "Checkout started",
                        context = mapOf("cartId" to "cart-123"))
                    val cartReq = Request.Builder().url("https://httpbin.org/get?cart=123").build()
                    runCatching { client.newCall(cartReq).execute().close() }
                    DevLensAndroid.log(DevLensLogLevel.INFO, "Checkout", "Cart loaded")
                    val paymentReq = Request.Builder().url("https://httpbin.org/post")
                        .post(okhttp3.RequestBody.create(null, "{\"amount\": 99}"))
                        .header("Content-Type", "application/json")
                        .build()
                    runCatching { client.newCall(paymentReq).execute().close() }
                    DevLensAndroid.log(DevLensLogLevel.INFO, "Checkout", "Payment submitted")
                }
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("Run Checkout Flow") }

        Button(onClick = {
            scope.launch(Dispatchers.IO) {
                val corrId = "checkout-fail-${System.currentTimeMillis()}"
                DevLensAndroid.withCorrelation(corrId) {
                    DevLensAndroid.log(DevLensLogLevel.INFO, "Checkout", "Checkout started (failure scenario)")
                    val failReq = Request.Builder().url("https://httpbin.org/status/500").build()
                    runCatching { client.newCall(failReq).execute().close() }
                    DevLensAndroid.log(DevLensLogLevel.ERROR, "Checkout", "Payment failed with 500",
                        throwable = RuntimeException("Payment gateway error"))
                }
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("Run Checkout Failure") }
    }
}

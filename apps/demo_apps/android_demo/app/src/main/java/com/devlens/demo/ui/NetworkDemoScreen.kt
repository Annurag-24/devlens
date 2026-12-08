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
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import okhttp3.OkHttpClient
import okhttp3.Request

@Composable
fun NetworkDemoScreen() {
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
        Text("Network Capture Demo", style = androidx.compose.material3.MaterialTheme.typography.titleMedium)

        Button(onClick = {
            scope.launch(Dispatchers.IO) {
                val req = Request.Builder().url("https://httpbin.org/get").build()
                runCatching { client.newCall(req).execute().close() }
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("GET 200 (httpbin)") }

        Button(onClick = {
            scope.launch(Dispatchers.IO) {
                val req = Request.Builder().url("https://httpbin.org/status/404").build()
                runCatching { client.newCall(req).execute().close() }
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("GET 404") }

        Button(onClick = {
            scope.launch(Dispatchers.IO) {
                val req = Request.Builder().url("https://httpbin.org/delay/5").build()
                val timedClient = client.newBuilder()
                    .callTimeout(2, java.util.concurrent.TimeUnit.SECONDS)
                    .build()
                runCatching { timedClient.newCall(req).execute().close() }
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("Timeout scenario") }

        Button(onClick = {
            scope.launch(Dispatchers.IO) {
                DevLensAndroid.withCorrelation("corr-checkout-001") {
                    val req = Request.Builder().url("https://httpbin.org/post")
                        .post(okhttp3.RequestBody.create(null, "{}"))
                        .header("Content-Type", "application/json")
                        .build()
                    runCatching { client.newCall(req).execute().close() }
                }
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("POST with correlation ID") }
    }
}

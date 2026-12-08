package com.devlens.demo.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.devlens.android.DevLensAndroid
import com.devlens.android.logging.DevLensLogLevel

@Composable
fun LogDemoScreen() {
    Column(
        modifier = Modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Text("Log Capture Demo", style = androidx.compose.material3.MaterialTheme.typography.titleMedium)

        Button(onClick = {
            DevLensAndroid.log(DevLensLogLevel.DEBUG, "Demo", "Debug: user tapped button")
        }, modifier = Modifier.fillMaxWidth()) { Text("Send DEBUG") }

        Button(onClick = {
            DevLensAndroid.log(DevLensLogLevel.INFO, "Demo", "Info: session started", context = mapOf("screen" to "logs"))
        }, modifier = Modifier.fillMaxWidth()) { Text("Send INFO with context") }

        Button(onClick = {
            DevLensAndroid.log(DevLensLogLevel.WARN, "Demo", "Warning: low memory")
        }, modifier = Modifier.fillMaxWidth()) { Text("Send WARN") }

        Button(onClick = {
            DevLensAndroid.log(DevLensLogLevel.ERROR, "Demo", "Error: failed to load",
                throwable = RuntimeException("Demo error"))
        }, modifier = Modifier.fillMaxWidth()) { Text("Send ERROR with throwable") }

        Button(onClick = {
            DevLensAndroid.withCorrelation("corr-demo-001") {
                DevLensAndroid.log(DevLensLogLevel.INFO, "Demo", "Correlated log 1")
                DevLensAndroid.log(DevLensLogLevel.INFO, "Demo", "Correlated log 2")
            }
        }, modifier = Modifier.fillMaxWidth()) { Text("Send Correlated Logs") }
    }
}

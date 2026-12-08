package com.devlens.demo.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.devlens.android.DevLensAndroid
import com.devlens.android.transport.ConnectionState

@Composable
fun ConnectionScreen() {
    var statusText by remember { mutableStateOf("Disconnected") }

    Column(
        modifier = Modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("DevLens Connection Demo", style = androidx.compose.material3.MaterialTheme.typography.titleMedium)
        Text("Status: $statusText")
        Spacer(Modifier.height(8.dp))

        Button(
            onClick = {
                DevLensAndroid.startSession()
                statusText = "Connecting..."
            },
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text("Connect")
        }

        OutlinedButton(
            onClick = {
                DevLensAndroid.dispose()
                statusText = "Disconnected"
            },
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text("Disconnect")
        }

        Button(
            onClick = { DevLensAndroid.refreshDeviceInfo() },
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text("Refresh Device Info")
        }
    }
}

package com.devlens.demo

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import com.devlens.demo.ui.ConnectionScreen
import com.devlens.demo.ui.LogDemoScreen
import com.devlens.demo.ui.NetworkDemoScreen
import com.devlens.demo.ui.TimelineDemoScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    DemoApp()
                }
            }
        }
    }
}

@Composable
private fun DemoApp() {
    var selectedTab by remember { mutableIntStateOf(0) }
    val tabs = listOf("Connection", "Logs", "Network", "Timeline")

    androidx.compose.foundation.layout.Column {
        TabRow(selectedTabIndex = selectedTab) {
            tabs.forEachIndexed { index, title ->
                Tab(
                    selected = selectedTab == index,
                    onClick = { selectedTab = index },
                    text = { Text(title) },
                )
            }
        }
        when (selectedTab) {
            0 -> ConnectionScreen()
            1 -> LogDemoScreen()
            2 -> NetworkDemoScreen()
            3 -> TimelineDemoScreen()
        }
    }
}

package com.devlens.demo

import android.app.Application
import com.devlens.android.DevLensAndroid
import com.devlens.android.DevLensAndroidConfig

class DemoApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        DevLensAndroid.init(
            application = this,
            config = DevLensAndroidConfig(
                host = "localhost",
                port = 8765,
                pairingToken = BuildConfig.DEVLENS_PAIRING_TOKEN,
                appId = "com.devlens.demo",
                appName = "DevLens Android Demo",
                enablePerformanceCapture = true,
            ),
        )
        DevLensAndroid.startSession()
    }
}

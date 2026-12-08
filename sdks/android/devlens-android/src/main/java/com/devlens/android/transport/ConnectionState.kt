package com.devlens.android.transport

enum class ConnectionState {
    Disconnected,
    Connecting,
    Handshaking,
    Connected,
    Reconnecting,
    Error,
}

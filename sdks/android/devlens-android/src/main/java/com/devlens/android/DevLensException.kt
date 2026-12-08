package com.devlens.android

open class DevLensException(message: String, cause: Throwable? = null) : Exception(message, cause)

class DevLensConfigException(message: String) : DevLensException(message)

class DevLensConnectionException(message: String, cause: Throwable? = null) :
    DevLensException(message, cause)

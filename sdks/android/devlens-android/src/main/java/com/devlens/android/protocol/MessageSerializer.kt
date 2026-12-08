package com.devlens.android.protocol

import org.json.JSONObject

object MessageSerializer {
    fun wrapMessage(type: String, payload: JSONObject): String {
        val envelope = JSONObject()
        envelope.put("type", type)
        envelope.put("payload", payload)
        return envelope.toString()
    }

    fun parseMessage(raw: String): Pair<String, JSONObject>? {
        return try {
            val json = JSONObject(raw)
            val type = json.getString("type")
            val payload = json.optJSONObject("payload") ?: JSONObject()
            Pair(type, payload)
        } catch (e: Exception) {
            null
        }
    }
}

package com.openlist.mobile.model.openlist

object Logger {
    // Copy-on-write: Go log callbacks iterate while listeners are added/removed.
    private val listeners = java.util.concurrent.CopyOnWriteArrayList<Listener>()

    fun addListener(listener: Listener) {
        listeners.add(listener)
    }

    fun removeListener(listener: Listener) {
        listeners.remove(listener)
    }

    interface Listener {
        fun onLog(level: Int, time: String, msg: String)
    }

    fun log(level: Int, time: String, msg: String) {
        listeners.forEach {
            it.onLog(level, time, msg)
        }
    }
}

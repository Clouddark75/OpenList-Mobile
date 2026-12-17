package com.openlist.mobile.model.openlist

import android.util.Log
import com.openlist.mobile.constant.LogLevel.Companion.toLevelString
import java.io.BufferedWriter
import java.io.File
import java.io.FileOutputStream
import java.io.OutputStreamWriter
import java.util.concurrent.LinkedBlockingQueue

/**
 * Persists the OpenList console ("cmd") output to `<dataDir>/log/cmd.log`.
 *
 * Lines are queued and written by a dedicated thread, so the Go logging callback
 * never waits on storage. The file is flushed when the queue drains, and rotated to
 * `cmd.log.1` once it exceeds [MAX_BYTES] (a single previous file is kept).
 */
object CmdLogFile {
    private const val TAG = "CmdLogFile"
    const val FILE_NAME = "cmd.log"
    private const val MAX_BYTES = 2L * 1024 * 1024

    private val queue = LinkedBlockingQueue<String>()
    private const val STOP = "\u0000stop-cmd-log"
    private val stopMarker = STOP

    @Volatile
    private var dir: File? = null
    private var thread: Thread? = null

    // Own listener (not the service's) so shutdown lines logged while the service
    // is already stopping still reach the file.
    private val listener = object : Logger.Listener {
        override fun onLog(level: Int, time: String, msg: String) = append(level, time, msg)
    }

    /** Starts (or retargets) logging into `<dataDir>/log/`; call before each server start. */
    @Synchronized
    fun open(dataDir: String) {
        val target = File(dataDir, "log")
        if (dir != target) {
            close()
            dir = target
            Logger.addListener(listener)
            thread = Thread({ writeLoop(target) }, "cmd-log-writer").apply {
                isDaemon = true
                start()
            }
        }
        queue.offer("---- session start ----")
    }

    /** Flushes what is queued and stops the writer thread. */
    @Synchronized
    fun close() {
        val t = thread ?: return
        Logger.removeListener(listener)
        dir = null
        thread = null
        queue.offer(stopMarker)
        runCatching { t.join(2000) }
    }

    private fun append(level: Int, time: String, msg: String) {
        if (dir == null) return
        queue.offer("$time ${level.toLevelString()} ${msg.trimEnd()}")
    }

    private fun writeLoop(target: File) {
        var writer: BufferedWriter? = null
        var file: File? = null
        try {
            target.mkdirs()
            file = File(target, FILE_NAME)
            writer = openWriter(file)
            Log.i(TAG, "writing to ${file.absolutePath}")
            while (true) {
                var line: String? = queue.take()
                var stop = false
                while (line != null) {
                    if (line === stopMarker) { stop = true; break }
                    writer!!.write(line)
                    writer.newLine()
                    line = queue.poll()
                }
                writer!!.flush()
                if (stop) break
                if (file.length() > MAX_BYTES) {
                    writer.close()
                    val old = File(target, "$FILE_NAME.1")
                    old.delete()
                    file.renameTo(old)
                    writer = openWriter(file)
                }
            }
        } catch (t: Throwable) {
            Log.w(TAG, "cmd log disabled: ${t.message}")
            dir = null
            queue.clear()
        } finally {
            runCatching { writer?.close() }
        }
    }

    private fun openWriter(file: File) =
        BufferedWriter(OutputStreamWriter(FileOutputStream(file, true), Charsets.UTF_8))
}

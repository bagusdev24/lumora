package com.example.lumora

import android.os.Handler
import android.os.Looper
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

/**
 * One background thread for Android's media parsers.
 *
 * A damaged file can keep such a parser busy for good, and nothing can stop it
 * from outside. After [timeoutMs] the caller gets an error and the next tasks
 * run on a fresh thread. The stuck one is left behind and frees its resources
 * if it ever returns. With [MAX_STUCK] left behind, new work is refused, so a
 * bad file cannot use up all threads and decoders.
 *
 * Called on the main thread; results arrive there too.
 */
internal class MediaWorker(
    private val timeoutMs: Long,
    private val onStuck: () -> Unit = {},
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val stuck = AtomicInteger()
    private var executor: ExecutorService = Executors.newSingleThreadExecutor()
    private var closed = false

    fun run(done: (Result<Any?>) -> Unit, work: () -> Any?) {
        if (closed || stuck.get() >= MAX_STUCK) {
            done(Result.failure(VideoFailure("failed")))
            return
        }
        executor.execute {
            val answered = AtomicBoolean()
            val watchdog = Runnable {
                if (answered.compareAndSet(false, true)) {
                    stuck.incrementAndGet()
                    replace()
                    done(Result.failure(VideoFailure("unreadable")))
                }
            }
            // Counted from here, not from the time spent waiting in line.
            mainHandler.postDelayed(watchdog, timeoutMs)
            val outcome = runCatching(work)
            mainHandler.removeCallbacks(watchdog)
            if (answered.compareAndSet(false, true)) {
                mainHandler.post { done(outcome) }
            } else {
                stuck.decrementAndGet()
            }
        }
    }

    private fun replace() {
        onStuck()
        if (closed) return
        val waiting = executor.shutdownNow()
        executor = Executors.newSingleThreadExecutor()
        waiting.forEach(executor::execute)
    }

    /** Runs [last] after everything in line, then ends the thread. */
    fun close(last: () -> Unit = {}) {
        if (closed) return
        closed = true
        executor.execute { runCatching(last) }
        executor.shutdown()
    }

    private companion object {
        const val MAX_STUCK = 3
    }
}

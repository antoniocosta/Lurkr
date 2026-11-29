package net.uncorp.lurkr

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.os.ResultReceiver

/**
 * The share sheet's "refine" step (Android 14 and up), run the moment an app is picked: hands the share back as it
 * is. It shows nothing, but it puts Lurkr on screen for an instant, which is what lets [ShareChosen] send the link a
 * second time right after (Android doesn't let an app that isn't on screen start another app).
 */
class ShareRefine : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        @Suppress("DEPRECATION") val share = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
        @Suppress("DEPRECATION") val reply = intent.getParcelableExtra<ResultReceiver>(Intent.EXTRA_RESULT_RECEIVER)
        reply?.send(RESULT_OK, Bundle().apply { putParcelable(Intent.EXTRA_INTENT, share) })
        finish()
    }
}

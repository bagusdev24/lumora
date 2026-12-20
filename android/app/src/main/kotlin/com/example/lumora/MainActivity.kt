package com.example.lumora

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// FlutterFragmentActivity is a ComponentActivity, which provides the Activity
// Result API used by the system photo picker and document picker.
class MainActivity : FlutterFragmentActivity() {
    private val mediaImport = MediaImportChannel(this)
    private val export = ExportChannel(this)
    private val multimedia = MultimediaChannel()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        mediaImport.attach(flutterEngine.dartExecutor.binaryMessenger)
        export.attach(flutterEngine.dartExecutor.binaryMessenger)
        multimedia.attach(flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onDestroy() {
        mediaImport.dispose()
        export.dispose()
        multimedia.dispose()
        super.onDestroy()
    }
}

package com.example.flutter_application_1

import android.os.Handler
import android.os.Looper
import android.os.Process
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.flutter_application_1/llama"

    // Thread d'inférence avec priorité normale (évite le throttling Android
    // qui bloquerait les threads ggml spawné depuis un thread background)
    private val executor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "llama-inference").apply {
            priority = Thread.NORM_PRIORITY
        }
    }
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        init { System.loadLibrary("llama_bridge") }
    }

    external fun loadModel(path: String): Boolean
    external fun generateResponse(prompt: String, maxTokens: Int): String
    external fun freeModel()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->

                when (call.method) {

                    "loadModel" -> {
                        val path = call.argument<String>("modelPath") ?: ""
                        executor.execute {
                            // Priorité foreground pour que les threads ggml héritent
                            // d'une priorité suffisante pour s'exécuter
                            Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT)
                            val ok = try { loadModel(path) } catch (e: Exception) { false }
                            mainHandler.post { result.success(ok) }
                        }
                    }

                    "generateResponse" -> {
                        val prompt    = call.argument<String>("prompt") ?: ""
                        val maxTokens = call.argument<Int>("maxTokens") ?: 80
                        executor.execute {
                            Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT)
                            val response = try {
                                generateResponse(prompt, maxTokens)
                            } catch (e: Exception) {
                                "Erreur : ${e.message}"
                            }
                            mainHandler.post { result.success(response) }
                        }
                    }

                    "freeModel" -> {
                        executor.execute {
                            try { freeModel() } catch (_: Exception) {}
                            mainHandler.post { result.success(true) }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}

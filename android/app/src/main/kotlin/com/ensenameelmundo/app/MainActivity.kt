package com.ensenameelmundo.app

import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Canal «ensename/asr»: comprueba si el reconocimiento de voz puede hacerse
 * DENTRO del dispositivo para un idioma. Si no, la app usa Whisper: así ningún
 * audio del niño acaba en un servidor (speech_to_text, sin reconocedor local,
 * cae en silencio al reconocedor en red).
 */
class MainActivity : FlutterActivity() {
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ensename/asr").setMethodCallHandler { call, result ->
            val lang = call.argument<String>("lang") ?: "es-ES"
            when (call.method) {
                "status" -> status(lang, result)
                "download" -> download(lang, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun intentFor(lang: String) = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
        putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang)
    }

    private fun matches(list: List<String>, lang: String): Boolean {
        val base = lang.substringBefore('-').lowercase()
        return list.any { it.equals(lang, true) || it.substringBefore('-').lowercase() == base }
    }

    private fun status(lang: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success(mapOf("onDevice" to false))
            return
        }
        val available = SpeechRecognizer.isOnDeviceRecognitionAvailable(this)
        if (!available || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            // API 31–32: hay reconocedor local pero no se puede preguntar por idiomas.
            result.success(mapOf("onDevice" to available))
            return
        }
        main.post {
            val recognizer = try {
                SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            } catch (e: Exception) {
                result.success(mapOf("onDevice" to false)); return@post
            }
            var answered = false
            fun reply(map: Map<String, Any>) {
                if (answered) return
                answered = true
                main.post { recognizer.destroy() }
                result.success(map)
            }
            try {
                recognizer.checkRecognitionSupport(intentFor(lang), Executors.newSingleThreadExecutor(),
                    object : RecognitionSupportCallback {
                        override fun onSupportResult(support: RecognitionSupport) {
                            reply(mapOf(
                                "onDevice" to true,
                                "installed" to matches(support.installedOnDeviceLanguages, lang),
                                "pending" to matches(support.pendingOnDeviceLanguages, lang),
                                "supported" to matches(support.supportedOnDeviceLanguages, lang),
                            ))
                        }
                        override fun onError(error: Int) {
                            reply(mapOf("onDevice" to true, "error" to error))
                        }
                    })
            } catch (e: Exception) {
                reply(mapOf("onDevice" to true, "error" to -1))
            }
            main.postDelayed({ reply(mapOf("onDevice" to true, "error" to -2)) }, 4000)
        }
    }

    /** Pide al sistema que descargue el paquete de voz local (Android 13+). */
    private fun download(lang: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            !SpeechRecognizer.isOnDeviceRecognitionAvailable(this)) {
            result.success(false); return
        }
        main.post {
            try {
                val r = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
                r.triggerModelDownload(intentFor(lang))
                main.postDelayed({ r.destroy() }, 2000)
                result.success(true)
            } catch (e: Exception) {
                result.success(false)
            }
        }
    }
}

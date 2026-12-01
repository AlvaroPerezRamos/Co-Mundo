package es.ull.comundo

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
 * Actividad principal.
 *
 * Expone el canal «co_mundo/asr», que comprueba si el reconocimiento de voz
 * puede hacerse DENTRO del dispositivo para un idioma. Si no es posible, la app
 * envía el audio directamente al modelo: así ningún audio del niño acaba en un
 * servidor (speech_to_text, sin reconocedor local, recurre en silencio al
 * reconocedor en red).
 */
class MainActivity : FlutterActivity() {
    private companion object {
        const val CHANNEL_NAME = "co_mundo/asr"
        const val DEFAULT_LANGUAGE = "es-ES"
        const val SUPPORT_CHECK_TIMEOUT_MILLISECONDS = 4000L
        const val DOWNLOAD_RECOGNIZER_RELEASE_DELAY_MILLISECONDS = 2000L
        const val ERROR_EXCEPTION = -1
        const val ERROR_TIMEOUT = -2
    }

    private val mainThreadHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            val language = call.argument<String>("lang") ?: DEFAULT_LANGUAGE
            when (call.method) {
                "status" -> reportOnDeviceStatus(language, result)
                "download" -> requestLanguageDownload(language, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun recognitionIntentFor(language: String) = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
        putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
    }

    /** Indica si [language] (o su idioma base, sin región) aparece en [languages]. */
    private fun containsLanguage(languages: List<String>, language: String): Boolean {
        val baseLanguage = language.substringBefore('-').lowercase()
        return languages.any { candidate ->
            candidate.equals(language, ignoreCase = true) || candidate.substringBefore('-').lowercase() == baseLanguage
        }
    }

    /**
     * Devuelve un mapa con:
     * - onDevice: si hay reconocedor local.
     * - installed / pending / supported: estado del idioma (Android 13+).
     * - error: código de error, si lo hubo.
     */
    private fun reportOnDeviceStatus(language: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success(mapOf("onDevice" to false))
            return
        }
        val onDeviceAvailable = SpeechRecognizer.isOnDeviceRecognitionAvailable(this)
        if (!onDeviceAvailable || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            // En API 31–32 hay reconocedor local, pero no se puede consultar por idioma.
            result.success(mapOf("onDevice" to onDeviceAvailable))
            return
        }
        mainThreadHandler.post {
            val recognizer = try {
                SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            } catch (exception: Exception) {
                result.success(mapOf("onDevice" to false))
                return@post
            }
            var alreadyAnswered = false
            fun answerOnce(status: Map<String, Any>) {
                if (alreadyAnswered) return
                alreadyAnswered = true
                // Se libera el reconocedor ANTES de responder. El servicio local
                // solo atiende una sesión a la vez: si Dart empieza a escuchar
                // mientras este sigue vivo, el sistema responde ERROR_RECOGNIZER_BUSY.
                mainThreadHandler.post {
                    recognizer.destroy()
                    result.success(status)
                }
            }
            try {
                recognizer.checkRecognitionSupport(
                    recognitionIntentFor(language),
                    Executors.newSingleThreadExecutor(),
                    object : RecognitionSupportCallback {
                        override fun onSupportResult(support: RecognitionSupport) {
                            answerOnce(
                                mapOf(
                                    "onDevice" to true,
                                    "installed" to containsLanguage(support.installedOnDeviceLanguages, language),
                                    "pending" to containsLanguage(support.pendingOnDeviceLanguages, language),
                                    "supported" to containsLanguage(support.supportedOnDeviceLanguages, language),
                                ),
                            )
                        }

                        override fun onError(error: Int) {
                            answerOnce(mapOf("onDevice" to true, "error" to error))
                        }
                    },
                )
            } catch (exception: Exception) {
                answerOnce(mapOf("onDevice" to true, "error" to ERROR_EXCEPTION))
            }
            mainThreadHandler.postDelayed(
                { answerOnce(mapOf("onDevice" to true, "error" to ERROR_TIMEOUT)) },
                SUPPORT_CHECK_TIMEOUT_MILLISECONDS,
            )
        }
    }

    /** Pide al sistema que descargue el paquete de voz local de [language] (Android 13+). */
    private fun requestLanguageDownload(language: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            !SpeechRecognizer.isOnDeviceRecognitionAvailable(this)
        ) {
            result.success(false)
            return
        }
        mainThreadHandler.post {
            try {
                val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
                recognizer.triggerModelDownload(recognitionIntentFor(language))
                mainThreadHandler.postDelayed({ recognizer.destroy() }, DOWNLOAD_RECOGNIZER_RELEASE_DELAY_MILLISECONDS)
                result.success(true)
            } catch (exception: Exception) {
                result.success(false)
            }
        }
    }
}

package com.ma.itbox

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    private val emailChannelName = "com.ma.itbox/email_launcher"
    private val securityChannelName = "com.ma.itbox/security"

    private val nativePrefsName = "itbox_native_prefs"
    private val privacyScreenPrefKey = "privacy_screen_enabled"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Disable Android Autofill heuristics app-wide so Password Manager / saved email
        // chips never appear in IT Box search boxes or corporate forms while keeping
        // normal keyboard word suggestions enabled.
        window.decorView.importantForAutofill = android.view.View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS
        // Re-apply persisted privacy flag before the first Flutter frame renders.
        val prefs = getSharedPreferences(nativePrefsName, Context.MODE_PRIVATE)
        if (prefs.getBoolean(privacyScreenPrefKey, false)) {
            applyPrivacyFlag(true)
        }
    }

    private fun applyPrivacyFlag(enabled: Boolean) {
        if (enabled) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                setRecentsScreenshotEnabled(false)
            }
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                setRecentsScreenshotEnabled(true)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, emailChannelName).setMethodCallHandler { call, result ->
            if (call.method == "sendEmailWithAttachment") {
                val filePath = call.argument<String>("filePath")
                val recipient = call.argument<String>("recipient") ?: ""
                val subject = call.argument<String>("subject") ?: ""
                val body = call.argument<String>("body") ?: ""

                try {
                    val emailIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "message/rfc822"
                        if (recipient.isNotEmpty()) {
                            putExtra(Intent.EXTRA_EMAIL, arrayOf(recipient))
                        }
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                        putExtra(Intent.EXTRA_TEXT, body)

                        if (!filePath.isNullOrEmpty()) {
                            val file = File(filePath)
                            val authority = "${applicationContext.packageName}.fileprovider"
                            val uri: Uri = FileProvider.getUriForFile(applicationContext, authority, file)
                            putExtra(Intent.EXTRA_STREAM, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                    }

                    val chooser = Intent.createChooser(emailIntent, "Choose Email App")
                    chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(chooser)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("EMAIL_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }

        // Security & Biometric App Lock (Expensy-mirrored architecture)
        MethodChannel(messenger, securityChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "canUseBiometrics" -> {
                    val bm = BiometricManager.from(this)
                    val authenticators = BiometricManager.Authenticators.BIOMETRIC_STRONG or
                        BiometricManager.Authenticators.BIOMETRIC_WEAK
                    result.success(bm.canAuthenticate(authenticators) == BiometricManager.BIOMETRIC_SUCCESS)
                }
                "authenticateBiometric" -> {
                    val title = call.argument<String>("title") ?: "Unlock IT Box"
                    val subtitle = call.argument<String>("subtitle") ?: "Authenticate to continue"
                    val cancelLabel = call.argument<String>("cancelLabel") ?: "Use PIN"
                    showBiometricPrompt(title, subtitle, cancelLabel, result)
                }
                "setSecureFlag" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val prefs = getSharedPreferences(nativePrefsName, Context.MODE_PRIVATE)
                    prefs.edit().putBoolean(privacyScreenPrefKey, enabled).apply()
                    runOnUiThread {
                        applyPrivacyFlag(enabled)
                        result.success(true)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun showBiometricPrompt(
        title: String,
        subtitle: String,
        cancelLabel: String,
        result: MethodChannel.Result
    ) {
        val executor = ContextCompat.getMainExecutor(this)
        var answered = false
        val prompt = BiometricPrompt(
            this,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult) {
                    if (!answered) {
                        answered = true
                        result.success(true)
                    }
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    if (!answered) {
                        answered = true
                        result.success(false)
                    }
                }

                override fun onAuthenticationFailed() {
                    // User can retry inside the system biometric dialog
                }
            }
        )
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(title)
            .setSubtitle(subtitle)
            .setNegativeButtonText(cancelLabel)
            .setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_STRONG or
                    BiometricManager.Authenticators.BIOMETRIC_WEAK
            )
            .build()
        prompt.authenticate(info)
    }
}

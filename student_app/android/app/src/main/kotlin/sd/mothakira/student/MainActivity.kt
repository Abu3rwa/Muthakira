package sd.mothakira.student

import android.os.Build
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * App-scoped phone identity for paid activities.
 *
 * The hardware id is Android's app-scoped ANDROID_ID; the proof key lives in
 * the Android Keystore and cannot be exported. The vault key is a Keystore
 * AES-GCM key, so copied files are useless without this phone.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "bakir/activity_device"
    private val signingAlias = "bakir_activity_sign"
    private val vaultAlias = "bakir_activity_vault"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "identity" -> result.success(identity())
                        "sign" -> {
                            val message = call.argument<String>("message")
                            if (message == null) {
                                result.error("DEVICE_PROOF_INVALID", "Missing message", null)
                            } else {
                                result.success(sign(message))
                            }
                        }
                        "encrypt" -> {
                            val plain = call.argument<String>("plain")
                            if (plain == null) {
                                result.error("VAULT_UNAVAILABLE", "Missing payload", null)
                            } else {
                                result.success(encrypt(plain))
                            }
                        }
                        "decrypt" -> {
                            val sealed = call.argument<String>("sealed")
                            if (sealed == null) {
                                result.error("VAULT_UNAVAILABLE", "Missing payload", null)
                            } else {
                                result.success(decrypt(sealed))
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("DEVICE_UNSUPPORTED", error.message, null)
                }
            }
    }

    private fun identity(): Map<String, Any?> {
        val hardware = Settings.Secure.getString(
            applicationContext.contentResolver,
            Settings.Secure.ANDROID_ID,
        )
        if (hardware.isNullOrBlank()) {
            throw IllegalStateException("This phone has no usable hardware id")
        }
        val publicKey = signingKey().public
        return mapOf(
            "hardware" to hardware,
            "public_key" to Base64.encodeToString(publicKey.encoded, Base64.NO_WRAP),
            "label" to (Build.MODEL ?: "Android phone"),
            "platform" to "android",
        )
    }

    private fun signingKey(): KeyPair {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getEntry(signingAlias, null) as? KeyStore.PrivateKeyEntry
        if (existing != null) {
            return KeyPair(existing.certificate.publicKey, existing.privateKey)
        }
        val generator = KeyPairGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_EC,
            "AndroidKeyStore",
        )
        val spec = KeyGenParameterSpec.Builder(
            signingAlias,
            KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY,
        )
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .build()
        generator.initialize(spec)
        return generator.generateKeyPair()
    }

    private fun sign(message: String): String {
        val signer = Signature.getInstance("SHA256withECDSA")
        signer.initSign(signingKey().private)
        signer.update(message.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(signer.sign(), Base64.NO_WRAP)
    }

    private fun vaultKey(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(vaultAlias, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore",
        )
        val spec = KeyGenParameterSpec.Builder(
            vaultAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun encrypt(plainBase64: String): String {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, vaultKey())
        val iv = cipher.iv
        val body = cipher.doFinal(Base64.decode(plainBase64, Base64.NO_WRAP))
        return Base64.encodeToString(iv + body, Base64.NO_WRAP)
    }

    private fun decrypt(sealedBase64: String): String {
        val combined = Base64.decode(sealedBase64, Base64.NO_WRAP)
        if (combined.size < 12) throw IllegalArgumentException("Malformed vault payload")
        val iv = combined.copyOfRange(0, 12)
        val body = combined.copyOfRange(12, combined.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, vaultKey(), GCMParameterSpec(128, iv))
        return Base64.encodeToString(cipher.doFinal(body), Base64.NO_WRAP)
    }
}

package com.sketchchaos.sketch_chaos

import android.content.ContentValues
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.net.Inet4Address
import java.net.NetworkInterface
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.sketchchaos.app/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getFilesDir" -> {
                        result.success(filesDir.absolutePath)
                    }
                    "getLocalIps" -> {
                        result.success(getLocalIpv4Addresses())
                    }
                    "saveImage" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "sketch_${System.currentTimeMillis()}.png"
                        if (bytes == null) {
                            result.success(false)
                        } else {
                            result.success(saveImageToGallery(bytes, fileName))
                        }
                    }
                    "shareImage" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val text = call.argument<String>("text") ?: "Check out my SketchChaos drawing!"
                        val fileName = call.argument<String>("fileName") ?: "sketchchaos.png"
                        if (bytes != null) {
                            shareImage(bytes, fileName, text)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(intent, "Share SketchChaos"))
                        result.success(true)
                    }
                    "playSound" -> {
                        val sound = call.argument<String>("sound") ?: "pop"
                        playSynthesizedSound(sound)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getLocalIpv4Addresses(): List<String> {
        val ips = mutableListOf<String>()
        try {
            val interfaces = NetworkInterface.getNetworkInterfaces()
            while (interfaces.hasMoreElements()) {
                val iface = interfaces.nextElement()
                if (!iface.isUp || iface.isLoopback) continue
                val addrs = iface.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (addr is Inet4Address && !addr.isLoopbackAddress) {
                        val host = addr.hostAddress ?: continue
                        if (host.startsWith("192.168.") || host.startsWith("10.") || host.startsWith("172.")) {
                            ips.add(0, host)
                        } else {
                            ips.add(host)
                        }
                    }
                }
            }
        } catch (_: Exception) {}
        return ips
    }

    private fun saveImageToGallery(bytes: ByteArray, fileName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/SketchChaos")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val uri: Uri? = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                if (uri != null) {
                    contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                    values.clear()
                    values.put(MediaStore.Images.Media.IS_PENDING, 0)
                    contentResolver.update(uri, values, null, null)
                    true
                } else false
            } else {
                val dir = File(getExternalFilesDir(Environment.DIRECTORY_PICTURES), "SketchChaos")
                dir.mkdirs()
                FileOutputStream(File(dir, fileName)).use { it.write(bytes) }
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun shareImage(bytes: ByteArray, fileName: String, text: String) {
        try {
            val sharedDir = File(cacheDir, "shared_images")
            sharedDir.mkdirs()
            val file = File(sharedDir, fileName)
            FileOutputStream(file).use { it.write(bytes) }
            val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", file)
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_TEXT, text)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, "Share Drawing"))
        } catch (_: Exception) {}
    }

    private fun playSynthesizedSound(kind: String) {
        thread(isDaemon = true) {
            try {
                val notes: List<Pair<Double, Int>> = when (kind) {
                    "correct" -> listOf(523.25 to 75, 659.25 to 75, 783.99 to 110, 1046.5 to 170)
                    "close" -> listOf(440.0 to 70, 523.25 to 90)
                    "tick" -> listOf(880.0 to 40)
                    "sabotage" -> listOf(300.0 to 60, 220.0 to 70, 420.0 to 70, 170.0 to 120)
                    "fanfare" -> listOf(523.25 to 90, 659.25 to 90, 783.99 to 90, 1046.5 to 260)
                    "start" -> listOf(392.0 to 70, 523.25 to 70, 659.25 to 130)
                    "undo" -> listOf(420.0 to 45, 310.0 to 55)
                    "wrong" -> listOf(220.0 to 90, 180.0 to 110)
                    "reaction" -> listOf(660.0 to 45, 880.0 to 55)
                    else -> listOf(580.0 to 45)
                }
                val sampleRate = 22050
                val totalSamples = notes.sumOf { (sampleRate * it.second) / 1000 }
                val pcm = ShortArray(totalSamples)
                var offset = 0
                for ((freq, ms) in notes) {
                    val count = (sampleRate * ms) / 1000
                    for (i in 0 until count) {
                        val t = i.toDouble() / sampleRate
                        val env = when {
                            i < 220 -> i / 220.0
                            i > count - 350 -> (count - i).coerceAtLeast(0) / 350.0
                            else -> 1.0
                        }
                        val wave = sin(2.0 * PI * freq * t) * 0.65 + sin(4.0 * PI * freq * t) * 0.15
                        pcm[offset + i] = (wave * env * 12000).toInt().toShort()
                    }
                    offset += count
                }
                val track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_GAME)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(sampleRate)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(pcm.size * 2)
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .build()
                track.write(pcm, 0, pcm.size)
                track.play()
                Thread.sleep((totalSamples * 1000L) / sampleRate + 60L)
                track.release()
            } catch (_: Exception) {}
        }
    }
}

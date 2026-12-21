package com.fangshi.android.fs_music

import android.content.Context
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.view.KeyEvent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {

    private var volumeChannel: MethodChannel? = null

    private val audioManager by lazy {
        getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    @Volatile
    private var volumeKeyEnabled = false

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (volumeKeyEnabled && hasWindowFocus() &&
            event.action == KeyEvent.ACTION_DOWN &&
            (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
                event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            // 只消费按键，不改系统媒体音量；长按每两次重复回调一次，
            // 避免 50ms 级的重复事件让 App 音量跳太快。
            if (event.repeatCount == 0 || event.repeatCount % 2 == 0) {
                volumeChannel?.invokeMethod(
                    "adjust",
                    if (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP) "up" else "down"
                )
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        //扫描时探测音频时长（MediaMetadataRetriever 原生读元数据）：
        //不占用播放器实例（just_audio_background 全局只允许一个播放器）
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fs_music/metadata")
            .setMethodCallHandler { call, result ->
                if (call.method == "getDuration") {
                    val path = call.argument<String>("path")
                    val retriever = MediaMetadataRetriever()
                    try {
                        retriever.setDataSource(path)
                        val ms = retriever.extractMetadata(
                            MediaMetadataRetriever.METADATA_KEY_DURATION
                        )
                        result.success(ms?.toLongOrNull() ?: 0L)
                    } catch (e: Exception) {
                        //读取失败：返回 0，由 Dart 侧兜底
                        result.success(0L)
                    } finally {
                        retriever.release()
                    }
                } else {
                    result.notImplemented()
                }
            }

        //v1.2.2 P1：前台音量键微调开关
        volumeChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "fs_music/volume_keys"
        )
        volumeChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "setEnabled" -> {
                    volumeKeyEnabled = call.arguments as? Boolean ?: false
                    result.success(true)
                }
                "getSystemVolumePercent" -> {
                    val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    if (max <= 0) {
                        result.success(null)
                    } else {
                        val cur = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                        result.success(cur * 100.0 / max)
                    }
                }
                "setSystemVolumePercent" -> {
                    val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    if (max <= 0) {
                        result.success(null)
                    } else {
                        val pct = (call.arguments as? Number)?.toDouble() ?: 0.0
                        val index = Math.round(pct / 100.0 * max)
                            .toInt()
                            .coerceIn(0, max)
                        // flag=0：不弹出系统音量面板，由 App 的 HUD 展示。
                        audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, index, 0)
                        result.success(index * 100.0 / max)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}

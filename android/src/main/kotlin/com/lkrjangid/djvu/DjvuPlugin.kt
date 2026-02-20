package com.lkrjangid.djvu

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.annotation.NonNull
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.io.ByteArrayOutputStream
import java.io.File

/** DjvuPlugin */
class DjvuPlugin: FlutterPlugin, MethodCallHandler {
  private lateinit var channel : MethodChannel
  private lateinit var context: Context
  private lateinit var djvuJni: DjvuJni

  override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "djvu")
    channel.setMethodCallHandler(this)
    context = flutterPluginBinding.applicationContext
    djvuJni = DjvuJni()
  }

  override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
    try {
      when (call.method) {
        "getPageCount" -> {
          val filePath = call.argument<String>("filePath")
          if (filePath != null) {
            result.success(djvuJni.getPageCount(filePath))
          } else {
            result.error("INVALID_ARGUMENT", "File path is required", null)
          }
        }
        "extractText" -> {
          val filePath = call.argument<String>("filePath")
          val pageNumber = call.argument<Int>("pageNumber") ?: 0
          if (filePath != null) {
            result.success(djvuJni.extractText(filePath, pageNumber))
          } else {
            result.error("INVALID_ARGUMENT", "File path is required", null)
          }
        }
        "renderPage" -> {
          val filePath = call.argument<String>("filePath")
          val pageNumber = call.argument<Int>("pageNumber") ?: 0
          val width = call.argument<Int>("width")
          val height = call.argument<Int>("height")

          if (filePath != null) {
            val imageBytes = djvuJni.renderPage(filePath, pageNumber, width, height)
            result.success(imageBytes)
          } else {
            result.error("INVALID_ARGUMENT", "File path is required", null)
          }
        }
        "getMetadata" -> {
          val filePath = call.argument<String>("filePath")
          if (filePath != null) {
            result.success(djvuJni.getMetadata(filePath))
          } else {
            result.error("INVALID_ARGUMENT", "File path is required", null)
          }
        }
        "isValidDjvu" -> {
          val filePath = call.argument<String>("filePath")
          if (filePath != null) {
            result.success(djvuJni.isValidDjvu(filePath))
          } else {
            result.error("INVALID_ARGUMENT", "File path is required", null)
          }
        }
        else -> {
          result.notImplemented()
        }
      }
    } catch (e: Exception) {
      result.error("EXCEPTION", e.message, e.stackTraceToString())
    }
  }

  override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }
}

// DjvuJni.kt - JNI interface to the native code
class DjvuJni {
  init {
    System.loadLibrary("djvunative")
  }

  external fun getPageCount(filePath: String): Int

  external fun extractText(filePath: String, pageNumber: Int): String

  external fun renderPage(filePath: String, pageNumber: Int, width: Int?, height: Int?): ByteArray

  external fun getMetadata(filePath: String): Map<String, String>

  external fun isValidDjvu(filePath: String): Boolean
}
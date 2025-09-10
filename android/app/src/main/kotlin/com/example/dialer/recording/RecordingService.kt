package com.example.dialer.recording

import android.Manifest
import android.app.Service
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Binder
import android.os.Environment
import android.os.IBinder
import android.util.Log
import androidx.core.content.ContextCompat
import java.io.File
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.*

class RecordingService : Service() {

    private val binder = LocalBinder()
    private var mediaRecorder: MediaRecorder? = null
    private var outputFilePath: String? = null
    private var isRecording = false

    inner class LocalBinder : Binder() {
        fun getService(): RecordingService = this@RecordingService
    }

    override fun onBind(intent: Intent?): IBinder = binder

    /**
     * Starts a new call recording.
     * @param phoneNumber The phone number associated with the call.
     * @return The path to the recorded file, or null if recording failed.
     */
    fun startRecording(phoneNumber: String): String? {
        // Check recording permission before attempting to start
        if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.RECORD_AUDIO
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            Log.e("RecordingService", "Recording permission not granted")
            return null
        }

        if (isRecording) {
            Log.w("RecordingService", "Already recording.")
            return null
        }

        mediaRecorder = MediaRecorder().apply {
            setAudioSource(MediaRecorder.AudioSource.MIC)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
            val directory = getExternalFilesDir(Environment.DIRECTORY_MUSIC)
            outputFilePath = "$directory/REC_${phoneNumber}_$timestamp.m4a"
            setOutputFile(outputFilePath)
            try {
                prepare()
                start()
                isRecording = true
                Log.i("RecordingService", "Recording started: $outputFilePath")
                return outputFilePath
            } catch (e: IOException) {
                Log.e("RecordingService", "Failed to start recording", e)
                isRecording = false
                return null
            } catch (e: IllegalStateException) {
                Log.e("RecordingService", "Failed to start recording due to illegal state", e)
                isRecording = false
                return null
            }
        }
        return null
    }

    /**
     * Stops the current recording.
     * @return The path of the stopped recording file, or null if not recording.
     */
    fun stopRecording(): String? {
        if (!isRecording) {
            Log.w("RecordingService", "Not currently recording.")
            return null
        }
        return try {
            mediaRecorder?.stop()
            mediaRecorder?.reset()
            mediaRecorder?.release()
            mediaRecorder = null
            isRecording = false
            Log.i("RecordingService", "Recording stopped.")
            outputFilePath
        } catch (e: Exception) {
            Log.e("RecordingService", "Failed to stop recording", e)
            null
        }
    }

    /**
     * Checks if the service is currently recording.
     */
    fun isRecording(): Boolean {
        return isRecording
    }

    /**
     * Checks if the necessary permissions for recording are granted.
     * @return true if recording is possible, false otherwise.
     */
    fun canRecord(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    override fun onDestroy() {
        if (isRecording) {
            stopRecording()
        }
        super.onDestroy()
    }
}

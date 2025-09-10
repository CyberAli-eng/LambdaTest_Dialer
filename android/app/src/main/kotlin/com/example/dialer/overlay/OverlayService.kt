package com.example.dialer.overlay

import android.app.*
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.graphics.PixelFormat
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.telecom.TelecomManager
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.widget.ImageButton
import android.widget.TextView
import android.widget.Toast
import androidx.core.app.NotificationCompat
import com.example.dialer.MainActivity
import com.example.dialer.R
import com.example.dialer.recording.RecordingService
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.*

class OverlayService : Service() {

    private lateinit var audioManager: AudioManager
    private var recordingService: RecordingService? = null
    private var isBoundRecording = false
    private var isMuted = false
    private var isSpeakerOn = false
    private var currentRecordingPath: String? = null
    private var callStartTime: Long = 0
    private var callEndTime: Long = 0
    private var isRecordingActive = false

    private val recConn = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
            val binder = service as RecordingService.LocalBinder
            recordingService = binder.getService()
            isBoundRecording = true
        }
        override fun onServiceDisconnected(name: ComponentName?) {
            isBoundRecording = false
            recordingService = null
        }
    }

    companion object {
        const val CHANNEL_ID = "call_overlay_channel"
        const val NOTIF_ID = 5171
        const val EXTRA_NAME = "contactName"
        const val EXTRA_NUMBER = "phoneNumber"
        const val EXTRA_CALL_ID = "callId"

        // Add these companion object constants
        const val EXTRA_CALL_TYPE = "callType"
        const val EXTRA_IS_BLOCKED = "isBlocked"
        const val TYPE_INCOMING = "incoming"
        const val TYPE_OUTGOING = "outgoing"
        const val TYPE_MISSED = "missed" // Note: This state is for the app, not from the OS
    }

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null
    private var methodChannel: MethodChannel? = null
    private var timerHandler: Handler? = null
    private var timerRunnable: Runnable? = null
    private var callDurationSeconds: Int = 0

    // Add these class variables
    private var callType: String = TYPE_OUTGOING
    private var isBlocked: Boolean = false

    // Store call details for later use
    private var contactName: String = ""
    private var phoneNumber: String = ""
    private var callId: String = ""

    override fun onCreate() {
        super.onCreate()
        audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        // bind recording service
        bindService(Intent(this, RecordingService::class.java), recConn, Context.BIND_AUTO_CREATE)
        createChannel()

        // ✅ Attach to cached FlutterEngine from MainActivity
        val flutterEngine: FlutterEngine? = FlutterEngineCache.getInstance().get("my_engine_id")
        if (flutterEngine != null) {
            methodChannel = MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                "com.example.dialer/overlay_channel"
            )
        }

        callStartTime = System.currentTimeMillis()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        contactName = intent?.getStringExtra(EXTRA_NAME) ?: "Unknown"
        phoneNumber = intent?.getStringExtra(EXTRA_NUMBER) ?: ""
        callId = intent?.getStringExtra(EXTRA_CALL_ID) ?: generateCallId()

        // Update onStartCommand to handle call type
        callType = intent?.getStringExtra(EXTRA_CALL_TYPE) ?: TYPE_OUTGOING
        isBlocked = intent?.getBooleanExtra(EXTRA_IS_BLOCKED, false) ?: false

        callStartTime = System.currentTimeMillis()

        startForeground(NOTIF_ID, buildNotification(contactName, phoneNumber))
        showOverlay(contactName, phoneNumber)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        callEndTime = System.currentTimeMillis()

        // Stop recording if active
        if (isRecordingActive && isBoundRecording) {
            val savedPath = recordingService?.stopRecording()
            if (savedPath != null) {
                notifyFlutterRecordingSaved(savedPath)
            }
        }

        if (isBoundRecording) {
            unbindService(recConn)
            isBoundRecording = false
        }

        // Stop timer
        timerHandler?.removeCallbacksAndMessages(null)

        overlayView?.let { windowManager.removeView(it) }
        overlayView = null

        // Notify Flutter that call ended with details
        notifyFlutterCallEndedWithDetails()

        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun generateCallId(): String {
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
        return "${phoneNumber}_$timestamp"
    }

    private fun showOverlay(name: String, number: String) {
        if (overlayView != null) return

        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        val inflater = getSystemService(LAYOUT_INFLATER_SERVICE) as LayoutInflater
        overlayView = inflater.inflate(R.layout.call_overlay, null)

        val tvName = overlayView!!.findViewById<TextView>(R.id.contactName)
        val tvNumber = overlayView!!.findViewById<TextView>(R.id.phoneNumber)
        val tvTimer = overlayView!!.findViewById<TextView>(R.id.callDuration)
        val tabMy = overlayView!!.findViewById<TextView>(R.id.tabMyDetails)
        val tabScript = overlayView!!.findViewById<TextView>(R.id.tabCallScript)
        val tabContent = overlayView!!.findViewById<TextView>(R.id.tabContent)
        val muteButton = overlayView!!.findViewById<ImageButton>(R.id.muteButton)
        val speakerButton = overlayView!!.findViewById<ImageButton>(R.id.speakerButton)
        val recordButton = overlayView!!.findViewById<ImageButton>(R.id.recordButton)
        val endCallButton = overlayView!!.findViewById<ImageButton>(R.id.endCallButton)
        val keypadButton = overlayView!!.findViewById<ImageButton>(R.id.keypadButton)
        val moreButton = overlayView!!.findViewById<ImageButton>(R.id.moreButton)

        tvName.text = name
        tvNumber.text = number

        // Timer setup
        timerHandler = Handler(Looper.getMainLooper())
        timerRunnable = object : Runnable {
            override fun run() {
                callDurationSeconds++
                tvTimer.text = String.format("%02d:%02d", callDurationSeconds / 60, callDurationSeconds % 60)
                timerHandler?.postDelayed(this, 1000)
            }
        }
        timerHandler?.postDelayed(timerRunnable as Runnable, 1000)

        // Stop timer when view is detached
        overlayView!!.addOnAttachStateChangeListener(object: View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) {}
            override fun onViewDetachedFromWindow(v: View) {
                timerHandler?.removeCallbacksAndMessages(null)
            }
        })

        // tabs (very simple toggle)
        fun selectTab(my: Boolean) {
            tabMy.setTextColor(getColor(R.color.blue))
            tabScript.setTextColor(0xFFCCCCCC.toInt())
            tabMy.setBackgroundResource(if (my) R.drawable.tab_selected_bg else R.drawable.tab_unselected_bg)
            tabScript.setBackgroundResource(if (!my) R.drawable.tab_selected_bg else R.drawable.tab_unselected_bg)
            tabContent.text = if (my) "Your details here…" else "Call script here…"
        }
        tabMy.setOnClickListener { selectTab(true) }
        tabScript.setOnClickListener { selectTab(false) }
        selectTab(true)

        // buttons
        keypadButton.setImageResource(R.drawable.ic_dialpad)
        keypadButton.setOnClickListener {
            methodChannel?.invokeMethod("showKeypad", null)
        }
        muteButton.setImageResource(R.drawable.ic_mic)
        muteButton.setOnClickListener {
            toggleMute()
            muteButton.setImageResource(if (isMuted) R.drawable.ic_mic_off else R.drawable.ic_mic)
        }
        speakerButton.setImageResource(R.drawable.ic_speaker_off)
        speakerButton.setOnClickListener {
            toggleSpeaker()
            speakerButton.setImageResource(if (isSpeakerOn) R.drawable.ic_speaker_on else R.drawable.ic_speaker_off)
        }
        recordButton.setImageResource(R.drawable.ic_record)
        recordButton.setOnClickListener {
            toggleRecording(recordButton, number)
        }

        moreButton.setImageResource(R.drawable.ic_more_horiz)
        moreButton.setOnClickListener {
            methodChannel?.invokeMethod("showMoreOptions", null)
        }

        endCallButton.setImageResource(R.drawable.ic_call_end)
        endCallButton.setOnClickListener {
            endNativeCall()
            stopSelf()
            bringAppToFront()
        }

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else WindowManager.LayoutParams.TYPE_PHONE
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply { gravity = Gravity.TOP }
        windowManager.addView(overlayView, lp)
    }

    private fun toggleRecording(recordButton: ImageButton, number: String) {
        if (isRecordingActive) {
            // Stop recording
            val savedPath = recordingService?.stopRecording()
            if (savedPath != null) {
                currentRecordingPath = savedPath
                notifyFlutterRecordingSaved(savedPath)
                recordButton.setImageResource(R.drawable.ic_record)
                isRecordingActive = false
                Toast.makeText(this, "Recording saved", Toast.LENGTH_SHORT).show()
            }
        } else {
            // Start recording
            val path = recordingService?.startRecording(number)
            if (path != null) {
                currentRecordingPath = path
                recordButton.setImageResource(R.drawable.ic_record_active)
                isRecordingActive = true
                Toast.makeText(this, "Recording started", Toast.LENGTH_SHORT).show()
            } else {
                Toast.makeText(this, "Failed to start recording", Toast.LENGTH_SHORT).show()
            }
        }
    }

    private fun endNativeCall() {
        try {
            val tm = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                tm.endCall()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun toggleMute() {
        isMuted = !isMuted
        audioManager.isMicrophoneMute = isMuted
        Toast.makeText(this, if (isMuted) "Microphone muted" else "Microphone unmuted", Toast.LENGTH_SHORT).show()
    }

    private fun toggleSpeaker() {
        isSpeakerOn = !isSpeakerOn
        audioManager.isSpeakerphoneOn = isSpeakerOn
        Toast.makeText(this, if (isSpeakerOn) "Speaker on" else "Speaker off", Toast.LENGTH_SHORT).show()
    }

    // Update notifyFlutterCallEndedWithDetails to include call type and blocked status
    private fun notifyFlutterCallEndedWithDetails() {
        val callData = mapOf(
            "callId" to callId,
            "contactName" to contactName,
            "phoneNumber" to phoneNumber,
            "callStart" to callStartTime,
            "callEnd" to callEndTime,
            "durationSeconds" to callDurationSeconds,
            "recordingPath" to currentRecordingPath,
            "callType" to callType,
            "missed" to (callDurationSeconds == 0 && callType == TYPE_INCOMING),
            "blocked" to isBlocked
        )
        methodChannel?.invokeMethod("callEndedWithDetails", callData)
    }

    private fun notifyFlutterRecordingSaved(path: String) {
        val recordingData = mapOf(
            "path" to path,
            "phoneNumber" to phoneNumber,
            "callId" to callId
        )
        methodChannel?.invokeMethod("recordingSaved", recordingData)
    }

    private fun buildNotification(name: String, number: String): Notification {
        val pi = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
            },
            PendingIntent.FLAG_IMMUTABLE
        )

        // Add stop call action
        val stopIntent = Intent(this, OverlayService::class.java).apply {
            action = "STOP_CALL"
        }
        val stopPi = PendingIntent.getService(
            this,
            0,
            stopIntent,
            PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("In call with $name")
            .setContentText(number)
            .setContentIntent(pi)
            .addAction(R.drawable.ic_call_end, "End Call", stopPi)
            .setOngoing(true)
            .build()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val chan = NotificationChannel(
                CHANNEL_ID,
                "Call Overlay",
                NotificationManager.IMPORTANCE_LOW
            )
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(chan)
        }
    }

    private fun bringAppToFront() {
        val intent = Intent(this, MainActivity::class.java)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        startActivity(intent)
    }
}
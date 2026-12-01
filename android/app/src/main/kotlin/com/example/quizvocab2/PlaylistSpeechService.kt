package com.example.quizvocab2

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import org.json.JSONObject
import java.io.File
import java.util.Locale

/** Foreground mediaPlayback service owns TTS and queue when Flutter is suspended. */
class PlaylistSpeechService : Service() {
    companion object {
        @Volatile var active = false
        @Volatile private var playing = false
        @Volatile private var index = 0
        @Volatile private var failure: String? = null
        @Volatile private var playlistId = ""
        fun snapshot(): Map<String, Any?> = mapOf("active" to active, "playing" to playing,
            "index" to index, "error" to failure, "playlistId" to playlistId)
    }
    private data class Part(val text: String, val locale: String)
    private data class Track(val label: String, val parts: List<Part>)
    private val handler = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = null
    private var ready = false
    private var tracks = emptyList<Track>()
    private var part = 0
    private var speed = .9f
    private var gap = 2000L
    private var repeat = "all"
    private var title = "WordWeaver"
    private var generation = 0
    private lateinit var media: MediaSession
    private lateinit var audio: AudioManager
    private lateinit var wake: PowerManager.WakeLock
    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT ||
            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK) handler.post { pausePlayback() }
    }
    private var focusRequest: AudioFocusRequest? = null
    private val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
    override fun onBind(intent: Intent?): IBinder? = null
    override fun onCreate() {
        super.onCreate()
        audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        wake = (getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "WordWeaver:Playlist")
        wake.setReferenceCounted(false)
        media = MediaSession(this, "WordWeaverPlaylist")
        media.setCallback(object : MediaSession.Callback() {
            override fun onPlay() = resumePlayback()
            override fun onPause() = pausePlayback()
            override fun onStop() = finishPlayback()
            override fun onSkipToNext() = jump(index + 1)
            override fun onSkipToPrevious() = jump(index - 1)
        }, handler)
        media.isActive = true
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel("wordweaver_audio", "WordWeaver audio playlists", NotificationManager.IMPORTANCE_LOW)
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager).createNotificationChannel(channel)
        }
        active = true
        tts = TextToSpeech(applicationContext) { status ->
            handler.post {
                if (status != TextToSpeech.SUCCESS) fail("Device speech engine unavailable")
                else {
                    ready = true
                    tts?.setAudioAttributes(attrs)
                    tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                        override fun onStart(id: String?) {}
                        override fun onDone(id: String?) { handler.post { completed(id) } }
                        override fun onError(id: String?) { handler.post { if (id == token()) fail("Speech synthesis failed") } }
                        override fun onError(id: String?, code: Int) { onError(id) }
                    })
                    if (playing) speak()
                }
            }
        }
    }
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "start" -> {
                startForeground(4201, notification())
                try {
                    cancelSpeech()
                    val file = File(cacheDir, "background-playlist.json")
                    val json = JSONObject(file.readText())
                    file.delete()
                    title = json.getString("title")
                    playlistId = json.getString("id")
                    repeat = json.getString("repeat")
                    speed = (json.getDouble("speed") * 2.0).toFloat().coerceIn(.5f,1.3f)
                    gap = json.getLong("gap").coerceIn(0,8)*1000
                    val array = json.getJSONArray("tracks")
                    tracks = (0 until array.length()).map { i ->
                        val tr = array.getJSONObject(i)
                        val p = tr.getJSONArray("parts")
                        Track(tr.getString("label"), (0 until p.length()).map { j ->
                            val item=p.getJSONObject(j);Part(item.getString("text"),item.getString("locale"))
                        })
                    }
                    require(tracks.isNotEmpty() && tracks.all { it.parts.isNotEmpty() })
                    index = json.getInt("index").coerceIn(0,tracks.lastIndex)
                    part=0;failure=null;playing=false;resumePlayback()
                } catch (e: Exception) { fail(e.message ?: "Cannot load playlist") }
            }
            "pause" -> pausePlayback()
            "resume" -> resumePlayback()
            "next" -> jump(index + 1)
            "previous" -> jump(index - 1)
            "jump" -> jump(intent.getIntExtra("index", 0))
            "stop" -> finishPlayback()
        }
        return START_NOT_STICKY
    }
    private fun token() = "$generation:$index:$part"
    private fun cancelSpeech() { generation++;handler.removeCallbacksAndMessages(null);tts?.stop() }
    private fun acquireFocus(): Boolean {
        val result = if (Build.VERSION.SDK_INT >= 26) {
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(attrs).setOnAudioFocusChangeListener(focusListener, handler)
                .setWillPauseWhenDucked(true).build()
            focusRequest=request;audio.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(focusListener,AudioManager.STREAM_MUSIC,AudioManager.AUDIOFOCUS_GAIN)
        }
        return result==AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }
    private fun releaseFocus() {
        if (Build.VERSION.SDK_INT >= 26) focusRequest?.let { audio.abandonAudioFocusRequest(it) }
        else { @Suppress("DEPRECATION") audio.abandonAudioFocus(focusListener) }
        focusRequest=null
        if(wake.isHeld)wake.release()
    }
    private fun resumePlayback() {
        if (tracks.isEmpty()||playing) return
        if(!acquireFocus()){fail("Audio focus unavailable");return}
        // Renew per spoken segment; no permanent wake lock after pause or stop.
        wake.acquire(180000L)
        playing=true;failure=null;refresh()
        if(ready)speak()
    }
    private fun pausePlayback() {
        playing=false;cancelSpeech();part=0;releaseFocus();refresh()
    }
    private fun jump(to: Int) {
        if(tracks.isEmpty())return
        val was=playing;cancelSpeech()
        index=((to%tracks.size)+tracks.size)%tracks.size;part=0;refresh()
        if(was&&ready)speak()
    }
    private fun speak() {
        if(!playing||!ready||tracks.isEmpty())return
        val p=tracks[index].parts[part]
        val engine=tts?:return
        if(wake.isHeld)wake.release()
        wake.acquire(180000L)
        val locale=Locale.forLanguageTag(p.locale)
        if(engine.setLanguage(locale)<TextToSpeech.LANG_AVAILABLE){fail("No installed voice for "+p.locale);return}
        engine.setSpeechRate(speed)
        val id=token()
        if(engine.speak(p.text,TextToSpeech.QUEUE_FLUSH,null,id)==TextToSpeech.ERROR){fail("Speech synthesis failed");return}
        handler.postDelayed({if(playing&&token()==id)fail("Speech timed out")},120000L)
    }
    private fun completed(id: String?) {
        if(!playing||id!=token())return
        handler.removeCallbacksAndMessages(null)
        val old=generation
        if(part+1<tracks[index].parts.size) {
            part++
            handler.postDelayed({if(playing&&old==generation)speak()},gap)
        } else {
            handler.postDelayed({
                if(playing&&old==generation){
                    part=0
                    if(repeat=="one"){}
                    else if(index+1<tracks.size)index++
                    else if(repeat=="all")index=0
                    else {finishPlayback();return@postDelayed}
                    refresh();speak()
                }
            },gap+500)
        }
    }
    private fun fail(message: String) {
        failure=message;playing=false;cancelSpeech();releaseFocus()
        stopForeground(true);stopSelf()
    }
    private fun finishPlayback() {
        playing=false;cancelSpeech();releaseFocus()
        stopForeground(true);stopSelf()
    }
    private fun pending(action: String, request: Int): PendingIntent =
        PendingIntent.getService(this,request,Intent(this,PlaylistSpeechService::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    private fun notification(): Notification {
        val launch=packageManager.getLaunchIntentForPackage(packageName)
        val open=launch?.let { PendingIntent.getActivity(this,0,it,PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE) }
        val builder=if(Build.VERSION.SDK_INT>=26)Notification.Builder(this,"wordweaver_audio") else Notification.Builder(this)
        val playAction=if(playing)"pause" else "resume"
        val playIcon=if(playing)android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        return builder.setSmallIcon(android.R.drawable.ic_media_play).setContentTitle(title)
            .setContentText(tracks.getOrNull(index)?.label ?: "Preparing playlist")
            .setContentIntent(open).setOngoing(playing).setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .addAction(Notification.Action.Builder(android.R.drawable.ic_media_previous,"Previous",pending("previous",1)).build())
            .addAction(Notification.Action.Builder(playIcon,if(playing)"Pause" else "Play",pending(playAction,2)).build())
            .addAction(Notification.Action.Builder(android.R.drawable.ic_media_next,"Next",pending("next",3)).build())
            .addAction(Notification.Action.Builder(android.R.drawable.ic_menu_close_clear_cancel,"Stop",pending("stop",4)).build())
            .setStyle(Notification.MediaStyle().setMediaSession(media.sessionToken).setShowActionsInCompactView(0,1,2))
            .build()
    }
    private fun refresh() {
        val state=if(playing)PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED
        media.setPlaybackState(PlaybackState.Builder().setActions(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_PLAY_PAUSE or PlaybackState.ACTION_STOP or PlaybackState.ACTION_SKIP_TO_NEXT or PlaybackState.ACTION_SKIP_TO_PREVIOUS)
            .setState(state,PlaybackState.PLAYBACK_POSITION_UNKNOWN,if(playing)1f else 0f).build())
        media.setMetadata(MediaMetadata.Builder().putString(MediaMetadata.METADATA_KEY_TITLE,tracks.getOrNull(index)?.label ?: title)
            .putString(MediaMetadata.METADATA_KEY_ARTIST,title).build())
        (getSystemService(NOTIFICATION_SERVICE) as NotificationManager).notify(4201,notification())
    }
    override fun onDestroy() {
        active=false;playing=false;cancelSpeech();releaseFocus()
        tts?.shutdown();tts=null;media.release();super.onDestroy()
    }
}

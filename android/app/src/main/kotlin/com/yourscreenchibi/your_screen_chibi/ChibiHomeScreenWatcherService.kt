package com.yourscreenchibi.your_screen_chibi

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Rect
import android.graphics.RectF
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo
import java.io.File

/**
 * Opt-in Android AccessibilityService tailored specifically for removing
 * app copies/shortcuts right from the Main Home Screen (NOT the All Apps drawer):
 *  1. Long-pressing an app shortcut on the Main Home Screen and tapping
 *     "Remove" / "Remove from Home" / "Kaldır" in the popup menu (including
 *     container LinearLayouts whose child TextView holds the "Remove" label or
 *     viewId contains "remove"),
 *  2. Popup-dismiss fallback when Android launchers close the long-press popup
 *     without emitting a standard click event and the selected shortcut vanishes
 *     from the Main Home Screen,
 *  3. Dragging a shortcut onto the top "× Remove" drop bar on Pixel / AOSP /
 *     OneUI / MIUI launchers.
 *
 * Explicitly ignores the All Apps drawer so scrolling/opening All Apps never
 * causes false triggers.
 */
class ChibiHomeScreenWatcherService : AccessibilityService() {

    companion object {
        private const val TAG = "ChibiHomeWatcher"

        @Volatile
        var isConnected: Boolean = false
            private set

        @Volatile
        var currentDetectedContext: String = "normal"
            private set

        @Volatile
        var lastRemovedHintNormX: Float? = null
            private set

        @Volatile
        var lastRemovedHintNormY: Float? = null
            private set

        private val IGNORED_CHROME_LABELS = setOf(
            "remove", "remove from home", "remove from home screen", "remove shortcut",
            "uninstall", "delete", "cancel", "app info", "widgets", "pause app",
            "wallpaper", "wallpaper & style", "home settings", "search", "google", "ok",
            "kaldır", "ana ekrandan kaldır", "ekrandan kaldır", "sil", "uygulamayı duraklat",
            "iptal", "uygulama bilgisi", "ana ekran", "ara", "select", "seç", "edit", "düzenle"
        )

        private val REMOVE_BUTTON_PHRASES = listOf(
            "remove from home", "remove shortcut", "remove from screen",
            "ana ekrandan kaldır", "ekrandan kaldır", "kısayolu kaldır",
            "remove", "kaldır", "delete", "sil", "uninstall"
        )

        private val EXPLICIT_HOME_REMOVE_PHRASES = listOf(
            "remove from home", "remove shortcut", "remove from screen",
            "ana ekrandan kaldır", "ekrandan kaldır", "kısayolu kaldır"
        )

        private val REMOVE_VIEW_ID_TOKENS = listOf(
            "remove", "delete_target", "drop_target_remove", "shortcut_remove", "menu_remove"
        )

        private val REMOVED_ANNOUNCEMENTS = listOf(
            "item removed", "removed from home", "shortcut removed",
            "removed", "kaldırıldı", "ana ekrandan kaldırıldı", "silindi"
        )

        private val EXPLICIT_HOME_ANNOUNCEMENTS = listOf(
            "removed from home", "shortcut removed", "item removed",
            "ana ekrandan kaldırıldı", "kısayol kaldırıldı"
        )

        private val ALL_APPS_MARKERS = listOf(
            "apps_list_view", "all_apps", "apps_view", "search_container_all_apps",
            "search apps", "uygulama ara", "uygulamalarda ara"
        )

        // Recents / Overview ("last used" app switcher) markers across ColorOS/realme UI, AOSP, OneUI & MIUI!
        private val RECENTS_CLASS_MARKERS = listOf(
            "recents", "overview", "taskview", "taskstack", "quickstep", "recentapp"
        )

        private val RECENTS_VIEW_ID_MARKERS = listOf(
            "recents", "overview_panel", "overview_actions", "task_view", "task_stack",
            "task_list", "task_thumbnail", "recent_task", "recent_app", "clear_all",
            "close_all", "oplus_recents", "snapshot", "recent_lock", "action_screenshot",
            "action_split", "dock_recents", "memory_info", "clear_button"
        )

        private val RECENTS_TEXT_MARKERS = listOf(
            "clear all", "close all", "recent apps", "no recent items", "no recent apps",
            "tümünü kapat", "tümünü temizle", "hepsini kapat", "hepsini temizle",
            "son kullanılan", "son uygulamalar", "yakın zamanda", "kapat tümü",
            "split screen", "floating window", "bölünmüş ekran", "kayan pencere"
        )

        private val RECENTS_ACTION_EXCLUSIONS = listOf(
            "close all", "clear all", "tümünü", "hepsini", "recent", "son kullanılan",
            "lock", "kilitle", "split", "bölünmüş", "float", "kayan", "manage", "memory",
            "ram", "clean", "temizle"
        )

        private val KNOWN_LAUNCHER_PACKAGES = setOf(
            "com.google.android.apps.nexuslauncher",
            "com.android.launcher3",
            "com.sec.android.app.launcher",
            "com.miui.home",
            "com.oppo.launcher",
            "com.oneplus.launcher",
            "com.huawei.android.launcher",
            "com.motorola.launcher3",
            "com.teslacoilsw.launcher"
        )

        private val CANCEL_PHRASES = listOf("cancel", "iptal", "undo", "geri al")

        private val VIDEO_PACKAGES = setOf(
            "com.google.android.youtube",
            "com.google.android.apps.youtube.kids",
            "com.google.android.youtube.tv",
            "app.revanced.android.youtube",
            "com.netflix.mediaclient",
            "tv.twitch.android.app",
            "com.disney.disneyplus",
            "com.amazon.avod.thirdpartyclient",
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trill",
            "org.videolan.vlc",
            "com.crunchyroll.crunchyroid",
            "com.mxtech.videoplayer.ad",
            "com.mxtech.videoplayer.pro",
            "com.vimeo.android.videoapp",
            "com.plexapp.android",
            "com.blutv.android",
            "com.exxen.android",
            "com.gain.android",
            "com.hbo.hbonow",
            "com.wbd.stream",
            "tv.danmaku.bili",
            "com.dailymotion.dailymotion",
            "org.xbmc.kodi"
        )

        private val BROWSER_OR_MEDIA_PACKAGES = setOf(
            "com.android.chrome",
            "org.mozilla.firefox",
            "com.microsoft.emmx",
            "com.brave.browser",
            "com.opera.browser",
            "com.sec.android.app.sbrowser",
            "com.google.android.apps.photos",
            "com.instagram.android"
        )

        private val BROWSER_VIDEO_HINTS = listOf(
            "youtube.com", "youtu.be", "netflix.com", "twitch.tv", "tiktok.com",
            "vimeo.com", "crunchyroll.com", "dailymotion.com", "reels", "video player"
        )

        private val GAME_PACKAGE_PREFIXES = listOf(
            "com.supercell.", "com.miHoYo.", "com.HoYoverse.", "com.riotgames.",
            "com.mojang.", "com.roblox.", "com.kiloo.", "com.king.", "com.innersloth.",
            "com.tencent.", "com.pubg.", "com.activision.", "com.ea.game.", "com.gameloft.",
            "com.garena.", "com.mobile.legends", "com.epicgames.", "com.nianticlabs.",
            "com.bandainamcoent.", "com.square_enix.", "com.kurogame.", "com.yo_star.",
            "com.nexon.", "com.zynga.", "com.playrix.", "com.miniclip.", "com.outfit7.",
            "com.rovio.", "com.zeptolab.", "com.halfbrick.", "com.devsisters.", "com.netease."
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var audioManager: AudioManager? = null
    private var powerManager: PowerManager? = null
    private var defaultLauncherPackage: String? = null
    private var lastLauncherCheckMs = 0L
    private var lastLauncherScanMs = 0L
    private var lastContextCheckMs = 0L
    private var lastKeyboardCheckMs = 0L
    private var lastReportedContext = "normal"
    private var pendingExitContext: String? = null
    private val pendingExitRunnable = Runnable {
        val next = pendingExitContext ?: return@Runnable
        pendingExitContext = null
        if (next != lastReportedContext) {
            lastReportedContext = next
            currentDetectedContext = next
            Log.i(TAG, "Foreground context debounced exit -> $next")
            ChibiOverlayService.notifyForegroundAppContext(next)
        }
    }
    private val gamePackageCache = HashMap<String, Boolean>()
    private var lastHomeSnapshot: Map<String, RectF> = emptyMap()
    private var lastKeyboardOpen = false
    private var lastKeyboardTopY = 0

    // Tracks Recents / Overview ("last used") screen so closing/swiping apps there NEVER fires delete!
    private var isInRecentsScreen = false
    private var lastRecentsSeenMs = 0L

    private val contextPollRunnable = object : Runnable {
        override fun run() {
            if (!isConnected) return
            val interactive = powerManager?.isInteractive != false
            if (interactive && ChibiOverlayService.isRunning) {
                checkKeyboardWindow(force = false)
                pollActiveApplicationWindow()
            }
            mainHandler.postDelayed(this, if (interactive) 900L else 4000L)
        }
    }

    // Tracks the specific Main Home Screen shortcut the user last long-pressed / touched
    private var lastSelectedIconLabel: String? = null
    private var lastSelectedIconRect: RectF? = null
    private var lastSelectedIconMs = 0L
    private var lastLongPressMs = 0L

    private var recentInteractionMs = 0L
    private var recentRemovePopupMs = 0L
    private var recentRemoveGestureMs = 0L
    private var lastFiredMs = 0L
    private var screenW = 1080f
    private var screenH = 2400f

    private data class LauncherScanResult(
        val inRecents: Boolean,
        val inAllApps: Boolean,
        val hasRemovePopup: Boolean,
        val shortcuts: HashMap<String, RectF>
    )

    private fun resetHomeRemovalTracking() {
        lastHomeSnapshot = emptyMap()
        lastSelectedIconLabel = null
        lastSelectedIconRect = null
        lastSelectedIconMs = 0L
        lastLongPressMs = 0L
        recentInteractionMs = 0L
        recentRemovePopupMs = 0L
        recentRemoveGestureMs = 0L
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        isConnected = true
        audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        refreshDisplayMetrics()
        refreshDefaultLauncher()
        mainHandler.removeCallbacks(contextPollRunnable)
        mainHandler.postDelayed(contextPollRunnable, 1200L)
        Log.i(TAG, "Connected (defaultLauncher=$defaultLauncherPackage)")
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        refreshDisplayMetrics()
    }

    override fun onDestroy() {
        isConnected = false
        currentDetectedContext = "normal"
        if (lastKeyboardOpen) {
            lastKeyboardOpen = false
            lastKeyboardTopY = 0
            ChibiOverlayService.notifyKeyboardState(false, 0)
        }
        mainHandler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    override fun onInterrupt() = Unit

    /**
     * Zero-IPC soft keyboard detection (uses ONLY AccessibilityWindowInfo type,
     * title metadata, and bounds — NEVER calls `win.root` across non-IME windows,
     * eliminating main-thread Binder freezes!).
     */
    private fun checkKeyboardWindow(force: Boolean = false) {
        val now = System.currentTimeMillis()
        if (!force && (now - lastKeyboardCheckMs) < 35L) return
        lastKeyboardCheckMs = now
        try {
            val winList = windows ?: return
            var detectedTop = 0
            val r = Rect()
            for (win in winList) {
                val isImeType = win.type == AccessibilityWindowInfo.TYPE_INPUT_METHOD
                val isImeTitle = if (!isImeType && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val title = win.title?.toString()?.lowercase() ?: ""
                    title.contains("keyboard") || title.contains("gboard") || title.contains("input")
                } else {
                    false
                }
                if (isImeType || isImeTitle) {
                    win.getBoundsInScreen(r)
                    if (r.height() >= (screenH * 0.16f) &&
                        r.top > (screenH * 0.22f) &&
                        r.top < (screenH * 0.90f)
                    ) {
                        detectedTop = r.top
                        break
                    }
                }
            }
            val isOpen = detectedTop > 0
            if (isOpen != lastKeyboardOpen ||
                (isOpen && kotlin.math.abs(detectedTop - lastKeyboardTopY) > 30)
            ) {
                lastKeyboardOpen = isOpen
                lastKeyboardTopY = detectedTop
                Log.i(TAG, "Keyboard state changed -> open=$isOpen topY=$detectedTop")
                ChibiOverlayService.notifyKeyboardState(isOpen, detectedTop)
            }
        } catch (_: Exception) {
        }
    }

    private fun isTransientOverlayPackage(pkg: String): Boolean {
        if (pkg.isEmpty() || pkg == packageName) return true
        val lower = pkg.lowercase()
        return lower == "android" ||
            lower == "com.android.systemui" ||
            lower == "com.google.android.gms" ||
            lower == "com.google.android.gsf" ||
            lower == "com.google.android.play.games" ||
            lower.contains("inputmethod") ||
            lower.contains("keyboard") ||
            lower.contains("gamespace") ||
            lower.contains("gametools") ||
            lower == "com.oplus.games" ||
            lower == "com.oplus.exsystemservice" ||
            lower == "com.oplus.safecenter" ||
            lower == "com.oplus.notificationmanager" ||
            lower == "com.oplus.uxdesign" ||
            lower.contains("permissioncontroller") ||
            lower.contains("packageinstaller")
    }

    private fun pollActiveApplicationWindow() {
        try {
            var activePkg: String? = null
            val winList = windows
            val r = Rect()
            if (winList != null) {
                // First pass: prefer a real full-size TYPE_APPLICATION window (ignores floating game bars/popups!)
                for (win in winList) {
                    if (win.type != AccessibilityWindowInfo.TYPE_APPLICATION) continue
                    win.getBoundsInScreen(r)
                    val isSubstantial = r.width() >= (screenW * 0.62f) && r.height() >= (screenH * 0.48f)
                    if (!isSubstantial) continue
                    val root = win.root ?: continue
                    val pkg = root.packageName?.toString()
                    @Suppress("DEPRECATION")
                    root.recycle()
                    if (!pkg.isNullOrEmpty() && !isTransientOverlayPackage(pkg)) {
                        activePkg = pkg
                        break
                    }
                }
            }
            if (activePkg == null) {
                val activeRoot = rootInActiveWindow
                if (activeRoot != null) {
                    val pkg = activeRoot.packageName?.toString()
                    @Suppress("DEPRECATION")
                    activeRoot.recycle()
                    if (!pkg.isNullOrEmpty() && !isTransientOverlayPackage(pkg)) {
                        activePkg = pkg
                    }
                }
            }
            val pkg = activePkg ?: return
            updateForegroundAppContext(pkg)
        } catch (_: Exception) {
        }
    }

    @Suppress("DEPRECATION")
    private fun updateForegroundAppContext(pkg: String) {
        if (isTransientOverlayPackage(pkg)) {
            return
        }
        val isHome = isLauncherPackage(pkg)
        val detected = when {
            isHome -> "normal"
            VIDEO_PACKAGES.contains(pkg) ||
                pkg.contains("videoplayer", ignoreCase = true) ||
                pkg.contains("youtube", ignoreCase = true) -> "video"
            isGamePackage(pkg) -> "game"
            BROWSER_OR_MEDIA_PACKAGES.contains(pkg) && isBrowserOrMediaPlayingVideo(pkg) -> "video"
            else -> "normal"
        }

        if (detected == lastReportedContext) {
            // Still in the same context (e.g., game/video still active!) -> cancel any pending exit!
            if (pendingExitContext != null) {
                pendingExitContext = null
                mainHandler.removeCallbacks(pendingExitRunnable)
            }
            return
        }

        // Entering "game" or "video" happens IMMEDIATELY; leaving "game"/"video" back to "normal"
        // is debounced (220ms for Home Launcher, 2200ms for transient popups/ads/loading screens)
        // so the elevator NEVER flickers up & down while gaming!
        if ((lastReportedContext == "game" || lastReportedContext == "video") && detected == "normal") {
            val delayMs = if (isHome) 220L else 2200L
            if (pendingExitContext != detected) {
                pendingExitContext = detected
                mainHandler.removeCallbacks(pendingExitRunnable)
                mainHandler.postDelayed(pendingExitRunnable, delayMs)
            }
            return
        }

        pendingExitContext = null
        mainHandler.removeCallbacks(pendingExitRunnable)
        lastReportedContext = detected
        currentDetectedContext = detected
        Log.i(TAG, "Foreground context changed -> $detected (pkg=$pkg)")
        ChibiOverlayService.notifyForegroundAppContext(detected)
    }

    private fun isBrowserOrMediaPlayingVideo(pkg: String): Boolean {
        val audioActive = audioManager?.isMusicActive == true
        if (!audioActive) return false
        val isLandscape = resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        if (isLandscape) return true
        // Inspect top browser address bar / player view text briefly (recycling every AccessibilityNodeInfo!)
        var targetRoot: AccessibilityNodeInfo? = null
        try {
            val winList = windows
            if (winList != null) {
                for (win in winList) {
                    if (win.type != AccessibilityWindowInfo.TYPE_APPLICATION) continue
                    val root = win.root ?: continue
                    if (root.packageName?.toString() == pkg) {
                        targetRoot = root
                        break
                    } else {
                        @Suppress("DEPRECATION")
                        root.recycle()
                    }
                }
            }
            if (targetRoot == null) {
                targetRoot = rootInActiveWindow
            }
        } catch (_: Exception) {
        }
        val root = targetRoot ?: return false
        return try {
            treeHasVideoHint(root, depth = 0)
        } finally {
            @Suppress("DEPRECATION")
            root.recycle()
        }
    }

    private fun treeHasVideoHint(node: AccessibilityNodeInfo?, depth: Int): Boolean {
        if (node == null || depth > 5) return false
        val text = (node.text?.toString() ?: "").lowercase()
        val desc = (node.contentDescription?.toString() ?: "").lowercase()
        val id = (node.viewIdResourceName ?: "").lowercase()
        if (BROWSER_VIDEO_HINTS.any { text.contains(it) || desc.contains(it) } ||
            id.contains("exo_") || id.contains("player_view") || id.contains("video_player")
        ) {
            return true
        }
        val count = node.childCount.coerceAtMost(12)
        for (i in 0 until count) {
            val child = node.getChild(i) ?: continue
            try {
                if (treeHasVideoHint(child, depth + 1)) return true
            } finally {
                @Suppress("DEPRECATION")
                child.recycle()
            }
        }
        return false
    }

    @Suppress("DEPRECATION")
    private fun isGamePackage(pkg: String): Boolean {
        gamePackageCache[pkg]?.let { return it }
        val result = if (GAME_PACKAGE_PREFIXES.any { pkg.startsWith(it, ignoreCase = true) }) {
            true
        } else {
            try {
                val info = packageManager.getApplicationInfo(pkg, PackageManager.GET_META_DATA)
                var isGame = false
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    info.category == ApplicationInfo.CATEGORY_GAME
                ) {
                    isGame = true
                } else if ((info.flags and ApplicationInfo.FLAG_IS_GAME) != 0) {
                    isGame = true
                } else if (info.metaData?.containsKey("com.google.android.gms.games.APP_ID") == true) {
                    isGame = true
                } else {
                    val nativeDir = info.nativeLibraryDir
                    if (!nativeDir.isNullOrEmpty()) {
                        val dir = File(nativeDir)
                        isGame = File(dir, "libunity.so").exists() ||
                            File(dir, "libUE4.so").exists() ||
                            File(dir, "libUnreal.so").exists() ||
                            File(dir, "libgodot_android.so").exists()
                    }
                }
                isGame
            } catch (_: Exception) {
                false
            }
        }
        if (gamePackageCache.size > 160) {
            gamePackageCache.clear()
        }
        gamePackageCache[pkg] = result
        return result
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || !ChibiOverlayService.isRunning) return

        // Check keyboard window IMMEDIATELY (TYPE_WINDOWS_CHANGED often has null packageName!)
        if (event.eventType == AccessibilityEvent.TYPE_WINDOWS_CHANGED ||
            event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
        ) {
            checkKeyboardWindow(force = event.eventType == AccessibilityEvent.TYPE_WINDOWS_CHANGED)
        } else if (event.eventType == AccessibilityEvent.TYPE_VIEW_FOCUSED) {
            checkKeyboardWindow(force = false)
        }

        val now = System.currentTimeMillis()
        if (now - lastLauncherCheckMs > 15_000L || defaultLauncherPackage == null) {
            refreshDefaultLauncher()
            lastLauncherCheckMs = now
        }

        val eventPkg = event.packageName?.toString() ?: return

        // Update Video Watching / Gaming foreground context cleanly!
        // While already in "game" or "video", ALWAYS verify via full-size active window scan
        // so transient popups / OEM game bars / ads can NEVER flicker the elevator!
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
            event.eventType == AccessibilityEvent.TYPE_WINDOWS_CHANGED
        ) {
            lastContextCheckMs = now
            if (lastReportedContext == "game" || lastReportedContext == "video") {
                pollActiveApplicationWindow()
            } else {
                updateForegroundAppContext(eventPkg)
            }
        } else if (event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED &&
            (now - lastContextCheckMs > 1200L)
        ) {
            lastContextCheckMs = now
            if (lastReportedContext == "game" || lastReportedContext == "video") {
                pollActiveApplicationWindow()
            } else {
                updateForegroundAppContext(eventPkg)
            }
        }

        // Strictly ignore non-launcher apps for shortcut removal (works reliably on Android 11–16!)
        if (!isLauncherPackage(eventPkg)) {
            if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
                val cls = event.className?.toString()?.lowercase() ?: ""
                if (RECENTS_CLASS_MARKERS.any { cls.contains(it) }) {
                    isInRecentsScreen = true
                    lastRecentsSeenMs = now
                }
                resetHomeRemovalTracking()
            }
            return
        }
        val launcherPkg = eventPkg

        // Fast Recents ("last used" app switcher) detection via event className BEFORE any tree scan!
        val eventClassLower = event.className?.toString()?.lowercase() ?: ""
        if (RECENTS_CLASS_MARKERS.any { eventClassLower.contains(it) }) {
            isInRecentsScreen = true
            lastRecentsSeenMs = now
            resetHomeRemovalTracking()
            return
        }

        // Throttle high-frequency launcher content updates (up to 60Hz during scroll!) so
        // Accessibility Binder scans NEVER bog down the phone's CPU or reaction speed!
        val isImmediateActionEvent =
            event.eventType == AccessibilityEvent.TYPE_VIEW_CLICKED ||
                event.eventType == AccessibilityEvent.TYPE_VIEW_LONG_CLICKED ||
                event.eventType == AccessibilityEvent.TYPE_ANNOUNCEMENT ||
                event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
        if (!isImmediateActionEvent && (now - lastLauncherScanMs) < 220L) {
            return
        }
        lastLauncherScanMs = now

        // Single-pass combined launcher scan (replaces 3 separate tree walks -> ~85% less Binder IPC!)
        val scan = scanLauncherState(launcherPkg)

        // Ignore Recents ("last used") & All Apps drawer completely!
        if (scan.inRecents) {
            isInRecentsScreen = true
            lastRecentsSeenMs = now
            resetHomeRemovalTracking()
            return
        }
        if (scan.inAllApps) {
            resetHomeRemovalTracking()
            return
        }

        // Post-Recents cooldown (1.8s): any lingering dismiss/redraw event right after closing
        // Recents or switching from "last used" NEVER triggers the app-delete animation!
        val inRecentsCooldown = (now - lastRecentsSeenMs) < 1800L
        if (isInRecentsScreen || inRecentsCooldown) {
            if (!inRecentsCooldown && scan.shortcuts.isNotEmpty()) {
                // Cleanly back on Main Home Screen -> establish fresh baseline without firing Trigger C!
                isInRecentsScreen = false
                lastHomeSnapshot = scan.shortcuts
            }
            return
        }

        val eventInfo = extractEventTextAndId(event)
        val eventText = eventInfo.first.lowercase()
        val eventViewId = eventInfo.second.lowercase()

        // Secondary guard: if the event itself came from a Recents button / view, mark Recents & abort!
        if (RECENTS_VIEW_ID_MARKERS.any { eventViewId.contains(it) } ||
            RECENTS_TEXT_MARKERS.any { eventText.contains(it) }
        ) {
            isInRecentsScreen = true
            lastRecentsSeenMs = now
            resetHomeRemovalTracking()
            return
        }

        val isCancel = CANCEL_PHRASES.any { eventText.contains(it) }
        val isRecentsExcludedAction = RECENTS_ACTION_EXCLUSIONS.any {
            eventText.contains(it) || eventViewId.contains(it)
        }
        val isExplicitHomeRemove = EXPLICIT_HOME_REMOVE_PHRASES.any { eventText.contains(it) }
        val looksLikeRemoveAction = !isCancel && !isRecentsExcludedAction && (
            isRemoveButtonText(eventText) ||
                REMOVE_VIEW_ID_TOKENS.any { eventViewId.contains(it) }
            )

        // 1. Track whichever Main Home Screen shortcut icon the user long-pressed or touched
        if (event.eventType == AccessibilityEvent.TYPE_VIEW_LONG_CLICKED) {
            lastLongPressMs = now
            recentInteractionMs = now
            if (!looksLikeRemoveAction) {
                captureSelectedIcon(event, now)
            }
        } else if (event.eventType == AccessibilityEvent.TYPE_VIEW_CLICKED ||
            event.eventType == AccessibilityEvent.TYPE_VIEW_FOCUSED ||
            event.eventType == AccessibilityEvent.TYPE_VIEW_SELECTED
        ) {
            recentInteractionMs = now
            if (!looksLikeRemoveAction) {
                captureSelectedIcon(event, now)
            }
        }

        // 2. TRIGGER A: Explicit Main-Screen "Remove" / "Remove from Home" popup button click!
        //    Requires EITHER an explicit Home-remove phrase OR a recent Home icon long-press / remove popup!
        val hasHomeRemoveContext = isExplicitHomeRemove ||
            (now - lastLongPressMs <= 12_000L) ||
            (now - recentRemovePopupMs <= 5000L)
        if (event.eventType == AccessibilityEvent.TYPE_VIEW_CLICKED &&
            looksLikeRemoveAction &&
            hasHomeRemoveContext
        ) {
            Log.i(TAG, "TRIGGER A: Remove clicked! text='$eventText' id='$eventViewId' selected='$lastSelectedIconLabel'")
            recentRemoveGestureMs = now
            val iconLabel = lastSelectedIconLabel
            val iconRect = lastSelectedIconRect
            if (iconLabel != null && (now - lastSelectedIconMs <= 12_000L)) {
                scheduleRemovalTrigger(iconLabel, iconRect, delayMs = 120L)
                return
            }
            // Fallback: diff Main Home Screen workspace right after popup closes!
            val preSnapshot = HashMap(lastHomeSnapshot)
            mainHandler.postDelayed({
                if (isInRecentsScreen || (System.currentTimeMillis() - lastRecentsSeenMs) < 1800L) {
                    return@postDelayed
                }
                val afterScan = scanLauncherState(launcherPkg)
                if (afterScan.inRecents || afterScan.inAllApps) return@postDelayed
                val vanished = preSnapshot.keys.firstOrNull { !afterScan.shortcuts.containsKey(it) }
                if (vanished != null) {
                    fireRemoval(vanished, preSnapshot[vanished])
                } else if (isExplicitHomeRemove) {
                    fireRemoval("App Shortcut", iconRect)
                }
            }, 200L)
            return
        }

        // 3. TRIGGER B: Launcher accessibility announcement (e.g. "Item removed", "Removed from Home")
        //    Requires either an explicit Home-shortcut announcement OR an active Home long-press / popup!
        val isExplicitHomeAnnouncement = EXPLICIT_HOME_ANNOUNCEMENTS.any { eventText.contains(it) }
        if (!isCancel &&
            !isRecentsExcludedAction &&
            event.eventType == AccessibilityEvent.TYPE_ANNOUNCEMENT &&
            REMOVED_ANNOUNCEMENTS.any { eventText.contains(it) } &&
            (isExplicitHomeAnnouncement || (now - lastLongPressMs <= 12_000L) || (now - recentRemovePopupMs <= 5000L))
        ) {
            Log.i(TAG, "TRIGGER B: Announcement '$eventText' selected='$lastSelectedIconLabel'")
            recentRemoveGestureMs = now
            val label = lastSelectedIconLabel ?: "App Shortcut"
            fireRemoval(label, lastSelectedIconRect)
            return
        }

        if (looksLikeRemoveAction && hasHomeRemoveContext) {
            recentRemoveGestureMs = now
            recentInteractionMs = now
        }

        // Detect when a long-press popup showing a "Remove" button is currently visible on the Home Screen!
        if (scan.hasRemovePopup) {
            recentRemovePopupMs = now
            recentInteractionMs = now
            // Do NOT overwrite lastHomeSnapshot while the popup menu is covering icons!
            return
        }

        // 4. TRIGGER C: Main Home Screen snapshot diff (handles launchers where tapping "Remove"
        //    dismisses a PopupWindow without firing a standard TYPE_VIEW_CLICKED event!)
        //    STRICTLY requires a real long-press, remove popup, or remove gesture (NEVER plain taps/swipes!).
        val current = scan.shortcuts
        if (current.isEmpty()) return

        if (lastHomeSnapshot.isNotEmpty()) {
            val missing = lastHomeSnapshot.keys.filter { !current.containsKey(it) }
            val stillPresentCount = lastHomeSnapshot.size - missing.size
            val overlapRatio = stillPresentCount.toFloat() / lastHomeSnapshot.size.toFloat()
            val addedCount = current.keys.count { !lastHomeSnapshot.containsKey(it) }

            val withinRemoveWindow =
                (now - recentRemovePopupMs <= 5000L) ||
                    (now - recentRemoveGestureMs <= 6500L) ||
                    (now - lastLongPressMs <= 9000L)

            val selectedMissing = lastSelectedIconLabel != null &&
                missing.contains(lastSelectedIconLabel) &&
                (now - lastSelectedIconMs <= 10_000L)

            val safeSingleIconRemoval =
                lastHomeSnapshot.size in 1..2 &&
                    missing.size == 1 &&
                    addedCount == 0 &&
                    (selectedMissing || (now - recentRemovePopupMs <= 5000L) || (now - recentRemoveGestureMs <= 6500L))

            val safeMultiIconRemoval =
                lastHomeSnapshot.size >= 3 &&
                    overlapRatio >= 0.55f &&
                    addedCount == 0 &&
                    missing.size in 1..2

            if (withinRemoveWindow && (safeMultiIconRemoval || safeSingleIconRemoval)) {
                val removedLabel = if (selectedMissing) lastSelectedIconLabel!! else missing.first()
                Log.i(TAG, "TRIGGER C: Home shortcut vanished '$removedLabel' (missing=$missing)")
                fireRemoval(removedLabel, lastHomeSnapshot[removedLabel])
            }
        }

        // Update clean Main Home Screen baseline snapshot
        if (current.size >= 1) {
            lastHomeSnapshot = current
        }
    }

    private fun scheduleRemovalTrigger(label: String, rect: RectF?, delayMs: Long) {
        mainHandler.postDelayed({
            fireRemoval(label, rect)
        }, delayMs)
    }

    private fun fireRemoval(removedLabel: String, rect: RectF?) {
        val now = System.currentTimeMillis()
        if (now - lastFiredMs < 3500L) return
        lastFiredMs = now

        val nx = (rect?.centerX() ?: 0.45f).coerceIn(0.16f, 0.84f)
        val ny = (rect?.centerY() ?: 0.24f).coerceIn(0.14f, 0.48f)
        lastRemovedHintNormX = nx
        lastRemovedHintNormY = ny
        lastLongPressMs = 0L
        recentRemoveGestureMs = 0L
        recentRemovePopupMs = 0L
        recentInteractionMs = 0L
        lastSelectedIconLabel = null
        lastSelectedIconRect = null

        Log.i(TAG, "Firing bin cutscene for '$removedLabel' at ($nx, $ny)")
        ChibiOverlayService.triggerAppRemovedFromHome(
            appLabel = removedLabel,
            normX = nx,
            normY = ny
        )
    }

    private fun captureSelectedIcon(event: AccessibilityEvent, now: Long) {
        val src = event.source
        try {
            var rawLabel: String? = null
            if (src != null) {
                rawLabel = findFirstLabelRecursive(src, depth = 0)
            }
            if (rawLabel.isNullOrEmpty() && !event.text.isNullOrEmpty()) {
                rawLabel = event.text.firstOrNull()?.toString()?.trim()
            }
            if (rawLabel.isNullOrEmpty()) {
                rawLabel = event.contentDescription?.toString()?.trim()
            }
            if (!rawLabel.isNullOrEmpty() && rawLabel.length in 1..30) {
                val lower = rawLabel.lowercase()
                if (!IGNORED_CHROME_LABELS.contains(lower) && !isRemoveButtonText(lower)) {
                    var rectF: RectF? = null
                    if (src != null) {
                        val r = Rect()
                        src.getBoundsInScreen(r)
                        val w = r.width().toFloat()
                        val h = r.height().toFloat()
                        if (w >= screenW * 0.05f && w <= screenW * 0.46f &&
                            h >= screenH * 0.03f && h <= screenH * 0.24f
                        ) {
                            rectF = RectF(
                                r.left / screenW,
                                r.top / screenH,
                                r.right / screenW,
                                r.bottom / screenH
                            )
                        }
                    }
                    // Also recover rect from cached Main Home Screen snapshot if node bounds were odd!
                    if (rectF == null) {
                        rectF = lastHomeSnapshot[rawLabel]
                    }
                    lastSelectedIconLabel = rawLabel
                    lastSelectedIconRect = rectF
                    lastSelectedIconMs = now
                }
            }
        } finally {
            @Suppress("DEPRECATION")
            src?.recycle()
        }
    }

    private fun findFirstLabelRecursive(node: AccessibilityNodeInfo, depth: Int): String? {
        val direct = (node.text ?: node.contentDescription)?.toString()?.trim()
        if (!direct.isNullOrEmpty()) return direct
        if (depth >= 2) return null
        val count = node.childCount
        for (i in 0 until count) {
            val child = node.getChild(i) ?: continue
            try {
                val found = findFirstLabelRecursive(child, depth + 1)
                if (!found.isNullOrEmpty()) return found
            } finally {
                @Suppress("DEPRECATION")
                child.recycle()
            }
        }
        return null
    }

    private fun extractEventTextAndId(event: AccessibilityEvent): Pair<String, String> {
        val sb = StringBuilder()
        val idSb = StringBuilder()
        event.text?.forEach { sb.append(it).append(' ') }
        event.contentDescription?.let { sb.append(it).append(' ') }
        val src = event.source
        if (src != null) {
            try {
                collectTextAndIdsRecursive(src, sb, idSb, depth = 0)
            } finally {
                @Suppress("DEPRECATION")
                src.recycle()
            }
        }
        return sb.toString().trim() to idSb.toString().trim()
    }

    private fun collectTextAndIdsRecursive(
        node: AccessibilityNodeInfo,
        textOut: StringBuilder,
        idOut: StringBuilder,
        depth: Int
    ) {
        node.text?.let { textOut.append(it).append(' ') }
        node.contentDescription?.let { textOut.append(it).append(' ') }
        node.viewIdResourceName?.let { idOut.append(it).append(' ') }
        if (depth >= 3) return
        val count = node.childCount
        for (i in 0 until count) {
            val child = node.getChild(i) ?: continue
            try {
                collectTextAndIdsRecursive(child, textOut, idOut, depth + 1)
            } finally {
                @Suppress("DEPRECATION")
                child.recycle()
            }
        }
    }

    private fun isRemoveButtonText(lower: String): Boolean {
        if (lower.isEmpty()) return false
        return REMOVE_BUTTON_PHRASES.any { phrase ->
            lower == phrase ||
                lower.startsWith("$phrase ") ||
                lower.endsWith(" $phrase") ||
                lower.contains(" $phrase ") ||
                lower.contains("remove from home") ||
                lower.contains("remove shortcut") ||
                lower.contains("ana ekrandan kaldır") ||
                lower.contains("ekrandan kaldır")
        }
    }

    private fun scanLauncherState(launcherPkg: String): LauncherScanResult {
        var inRecents = false
        var inAllApps = false
        var hasRemovePopup = false
        val shortcuts = HashMap<String, RectF>()
        val roots = ArrayList<AccessibilityNodeInfo>()

        val winList = try { windows } catch (_: Exception) { null }
        if (!winList.isNullOrEmpty()) {
            for (win in winList) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val winTitle = win.title?.toString()?.lowercase() ?: ""
                    if (RECENTS_TEXT_MARKERS.any { winTitle.contains(it) } ||
                        RECENTS_CLASS_MARKERS.any { winTitle.contains(it) }
                    ) {
                        inRecents = true
                    }
                }
                val root = win.root ?: continue
                if (root.packageName?.toString() == launcherPkg) {
                    roots.add(root)
                } else {
                    @Suppress("DEPRECATION")
                    root.recycle()
                }
            }
        }
        if (roots.isEmpty()) {
            val active = rootInActiveWindow
            if (active != null) {
                if (active.packageName?.toString() == launcherPkg) {
                    roots.add(active)
                } else {
                    @Suppress("DEPRECATION")
                    active.recycle()
                }
            }
        }

        if (inRecents) {
            for (root in roots) {
                @Suppress("DEPRECATION")
                root.recycle()
            }
            return LauncherScanResult(
                inRecents = true,
                inAllApps = false,
                hasRemovePopup = false,
                shortcuts = shortcuts
            )
        }

        val scratchRect = Rect()
        val visited = IntArray(1)
        val flags = BooleanArray(3) // [0]=inRecents, [1]=inAllApps, [2]=hasRemovePopup

        for (root in roots) {
            try {
                if (!flags[0] && !flags[1]) {
                    walkLauncherNodeSinglePass(
                        node = root,
                        depth = 0,
                        visited = visited,
                        flags = flags,
                        shortcuts = shortcuts,
                        scratchRect = scratchRect
                    )
                }
            } finally {
                @Suppress("DEPRECATION")
                root.recycle()
            }
        }

        inRecents = flags[0]
        inAllApps = flags[1]
        hasRemovePopup = !inRecents && !inAllApps && flags[2]
        if (inRecents || inAllApps) {
            shortcuts.clear()
        }
        return LauncherScanResult(
            inRecents = inRecents,
            inAllApps = inAllApps,
            hasRemovePopup = hasRemovePopup,
            shortcuts = shortcuts
        )
    }

    private fun walkLauncherNodeSinglePass(
        node: AccessibilityNodeInfo,
        depth: Int,
        visited: IntArray,
        flags: BooleanArray,
        shortcuts: MutableMap<String, RectF>,
        scratchRect: Rect
    ) {
        if (depth > 11 || visited[0] >= 180 || flags[0] || flags[1]) return
        if (!node.isVisibleToUser) return
        visited[0]++

        val id = node.viewIdResourceName?.lowercase() ?: ""
        val cls = node.className?.toString()?.lowercase() ?: ""
        val rawLabel = (node.text ?: node.contentDescription)?.toString()?.trim() ?: ""
        val lower = rawLabel.lowercase()

        // 1. Recents / Overview ("last used") detection (highest priority — aborts immediately!)
        if (RECENTS_CLASS_MARKERS.any { cls.contains(it) } ||
            RECENTS_VIEW_ID_MARKERS.any { id.contains(it) } ||
            (lower.isNotEmpty() && RECENTS_TEXT_MARKERS.any { lower == it || lower.contains(it) })
        ) {
            flags[0] = true
            return
        }

        // 2. All Apps drawer detection (only when visibly covering the main screen)
        if (ALL_APPS_MARKERS.any { id.contains(it) || lower == it }) {
            node.getBoundsInScreen(scratchRect)
            if (scratchRect.width() > screenW * 0.45f &&
                scratchRect.top < screenH * 0.45f &&
                scratchRect.bottom > screenH * 0.18f
            ) {
                flags[1] = true
                return
            }
        }

        // 3. Long-press Remove popup detection (excludes Recents buttons!)
        if (!flags[2]) {
            val isExcluded = RECENTS_ACTION_EXCLUSIONS.any { lower.contains(it) || id.contains(it) }
            if (!isExcluded && (isRemoveButtonText(lower) || REMOVE_VIEW_ID_TOKENS.any { id.contains(it) })) {
                flags[2] = true
            }
        }

        // 4. Main Home Screen shortcut tile collection
        if (shortcuts.size < 40 && rawLabel.length in 1..30) {
            val looksLikeShortcut =
                (node.isClickable || node.isLongClickable) &&
                    !IGNORED_CHROME_LABELS.contains(lower) &&
                    !isRemoveButtonText(lower)
            if (looksLikeShortcut) {
                node.getBoundsInScreen(scratchRect)
                val w = scratchRect.width().toFloat()
                val h = scratchRect.height().toFloat()
                val reasonableTile =
                    w >= screenW * 0.08f && w <= screenW * 0.36f &&
                        h >= screenH * 0.035f && h <= screenH * 0.18f &&
                        scratchRect.top >= (screenH * 0.05f) && scratchRect.bottom <= (screenH * 0.94f)
                if (reasonableTile) {
                    shortcuts[rawLabel] = RectF(
                        scratchRect.left / screenW,
                        scratchRect.top / screenH,
                        scratchRect.right / screenW,
                        scratchRect.bottom / screenH
                    )
                }
            }
        }

        val count = node.childCount
        for (i in 0 until count) {
            if (flags[0] || flags[1] || visited[0] >= 180) return
            val child = node.getChild(i) ?: continue
            try {
                walkLauncherNodeSinglePass(child, depth + 1, visited, flags, shortcuts, scratchRect)
            } finally {
                @Suppress("DEPRECATION")
                child.recycle()
            }
        }
    }

    private fun isLauncherPackage(pkg: String): Boolean {
        if (pkg.isEmpty() || pkg == packageName) return false
        if (pkg == defaultLauncherPackage) return true
        if (KNOWN_LAUNCHER_PACKAGES.contains(pkg)) return true
        return pkg.contains("launcher", ignoreCase = true) || pkg.endsWith(".home")
    }

    private fun refreshDefaultLauncher() {
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
            }
            val resolved = packageManager.resolveActivity(
                homeIntent,
                PackageManager.MATCH_DEFAULT_ONLY
            )
            val candidate = resolved?.activityInfo?.packageName
            if (!candidate.isNullOrEmpty() && candidate != "android") {
                defaultLauncherPackage = candidate
            }
        } catch (_: Exception) {
        }
    }

    private fun refreshDisplayMetrics() {
        try {
            val wm = getSystemService(WINDOW_SERVICE) as WindowManager
            val dm = DisplayMetrics()
            @Suppress("DEPRECATION")
            wm.defaultDisplay.getRealMetrics(dm)
            if (dm.widthPixels > 0 && dm.heightPixels > 0) {
                screenW = dm.widthPixels.toFloat()
                screenH = dm.heightPixels.toFloat()
            }
        } catch (_: Exception) {
        }
    }
}

import Foundation

/// Centralized interface copy. Event models never store localized text.
enum Strings {
    enum Key: String, CaseIterable {
        case appName
        case live
        case history
        case settings
        case close
        case cancel
        case save
        case delete
        case rename
        case export
        case share
        case done
        case back
        case errorTitle
        case language
        case coaching
        case review

        case liveTitle
        case liveSubtitle
        case liveReadyHint
        case liveRecordingHint
        case livePausedHint
        case liveNoSignal
        case liveTapToStart
        case recording
        case paused
        case idle
        case record
        case pause
        case resume
        case stop
        case elapsed
        case metricPitch
        case metricPace
        case metricStrain
        case pitchWaiting
        case paceWaiting
        case strainWaiting
        case strainLow
        case strainModerate
        case strainHigh
        case unitHz
        case unitSyllablesPerSecond
        case unitPercent
        case unitSeconds
        case newTakeName
        case pitchContourTitle
        case pitchContourSubtitle
        case timeDirection
        case liveEventsTitle
        case noLiveEvents

        case reviewTitle
        case reviewSubtitle
        case scorecardTitle
        case scorecardSubtitle
        case pitchStability
        case strainCount
        case pacingConsistency
        case averageBreathPause
        case scoreExcellent
        case scoreGood
        case scoreNeedsAttention
        case scoreUnavailable
        case noAnalyzedData
        case waveformTitle
        case waveformSubtitle
        case tapIssueMarker
        case playbackHint
        case play
        case pausePlayback
        case stopPlayback
        case issueAt
        case severity
        case metricJitter
        case metricBrightness
        case metricPaceIncrease
        case metricPauseDuration
        case noIssuesSummary

        case historyTitle
        case historySubtitle
        case emptyHistoryTitle
        case emptyHistoryMessage
        case renameTake
        case takeName
        case deleteTake
        case deleteConfirmation
        case exportAudio
        case recordedAt
        case duration
        case issues
        case openTake
        case sessionSaved

        case settingsTitle
        case settingsSubtitle
        case strainThreshold
        case strainThresholdHelp
        case rushingSensitivity
        case rushingSensitivityHelp
        case thresholdPercent
        case sensitivityPercent

        case eventPitchInstability
        case eventHighNoteStrain
        case eventVerseEndRushing
        case eventShortBreathPause
        case eventPitchInstabilityDescription
        case eventHighNoteStrainDescription
        case eventVerseEndRushingDescription
        case eventShortBreathPauseDescription
        case coachingPitchWobble
        case coachingHighNoteStrain
        case coachingRushing
        case coachingBreathPause
        case coachingStable

        case permissionTitle
        case permissionDenied
        case permissionMessage
        case grantPermission
        case openSettings
        case recordingError
        case audioEngineError
        case audioRouteChanged
        case audioInterrupted
        case saveError
        case deleteError
        case renameError
        case exportError
        case playbackError

        case accessibilityRecord
        case accessibilityPause
        case accessibilityResume
        case accessibilityStop
        case accessibilityIssueMarker
        case accessibilityWaveform
        case accessibilityLanguageSwitcher
        case accessibilitySettings
        case accessibilityLive
        case accessibilityHistory
    }

    private static let arabic: [Key: String] = [
        .appName: "مدرب الأداء الصوتي",
        .live: "التسجيل الحي",
        .history: "الجلسات",
        .settings: "الإعدادات",
        .close: "إغلاق",
        .cancel: "إلغاء",
        .save: "حفظ",
        .delete: "حذف",
        .rename: "إعادة تسمية",
        .export: "تصدير",
        .share: "مشاركة",
        .done: "تم",
        .back: "رجوع",
        .errorTitle: "تعذّر إتمام العملية",
        .language: "اللغة",
        .coaching: "التدريب",
        .review: "المراجعة",

        .liveTitle: "التدريب الصوتي الحي",
        .liveSubtitle: "تابع ثبات النغمة والوتيرة وإجهاد الصوت لحظيًا",
        .liveReadyHint: "اضغط على التسجيل لبدء الاستماع إلى صوتك",
        .liveRecordingHint: "غنِّ أو اقرأ بتلقائية، وسنرصد ثبات النغمة والوتيرة",
        .livePausedHint: "التسجيل متوقف مؤقتًا؛ اضغط متابعة للمتابعة",
        .liveNoSignal: "لا يوجد صوت واضح الآن",
        .liveTapToStart: "جاهز للبدء",
        .recording: "جارٍ التسجيل",
        .paused: "متوقف مؤقتًا",
        .idle: "جاهز",
        .record: "تسجيل",
        .pause: "إيقاف مؤقت",
        .resume: "متابعة",
        .stop: "إنهاء",
        .elapsed: "المدة",
        .metricPitch: "النغمة",
        .metricPace: "الوتيرة",
        .metricStrain: "الإجهاد",
        .pitchWaiting: "بانتظار النغمة",
        .paceWaiting: "بانتظار الوتيرة",
        .strainWaiting: "منخفض",
        .strainLow: "منخفض",
        .strainModerate: "متوسط",
        .strainHigh: "مرتفع",
        .unitHz: "هرتز",
        .unitSyllablesPerSecond: "مقطع/ث",
        .unitPercent: "٪",
        .unitSeconds: "ث",
        .newTakeName: "تسجيل %@",
        .pitchContourTitle: "خط النغمة والثبات",
        .pitchContourSubtitle: "آخر ١٢ ثانية · الزمن يتقدم من اليسار إلى اليمين",
        .timeDirection: "الزمن →",
        .liveEventsTitle: "الملاحظات اللحظية",
        .noLiveEvents: "لا توجد ملاحظات حتى الآن",

        .reviewTitle: "مراجعة الأداء",
        .reviewSubtitle: "استمع إلى اللحظات المهمة وراجع النتيجة",
        .scorecardTitle: "بطاقة التقييم",
        .scorecardSubtitle: "ملخص تحليل هذه الجلسة",
        .pitchStability: "ثبات النغمة",
        .strainCount: "مرات الإجهاد",
        .pacingConsistency: "ثبات الوتيرة",
        .averageBreathPause: "متوسط التنفس",
        .scoreExcellent: "ممتاز",
        .scoreGood: "جيد",
        .scoreNeedsAttention: "يحتاج انتباهًا",
        .scoreUnavailable: "لا توجد بيانات",
        .noAnalyzedData: "لم تتوفر عينات كافية للتحليل",
        .waveformTitle: "الموجة الصوتية",
        .waveformSubtitle: "اضغط على أي علامة للاستماع إلى مقطعها",
        .tapIssueMarker: "اضغط على علامة الملاحظة",
        .playbackHint: "تنتقل المقاطع إلى ١٫٥ ثانية قبل الملاحظة وتتكرر لمدة ٤ ثوانٍ",
        .play: "تشغيل",
        .pausePlayback: "إيقاف مؤقت",
        .stopPlayback: "إيقاف",
        .issueAt: "عند %@",
        .severity: "الشدة %@",
        .metricJitter: "تذبذب النغمة %.0f سنت",
        .metricBrightness: "سطوع الطيف %.0f٪",
        .metricPaceIncrease: "تسارع %.0f٪",
        .metricPauseDuration: "توقف %.2f ثانية",
        .noIssuesSummary: "لم يرصد التطبيق أي مشكلة واضحة في هذه الجلسة",

        .historyTitle: "الجلسات المحفوظة",
        .historySubtitle: "كل التسجيلات محفوظة محليًا على جهازك",
        .emptyHistoryTitle: "لا توجد جلسات بعد",
        .emptyHistoryMessage: "ابدأ تسجيلًا جديدًا من شاشة التدريب، وستظهر الجلسة هنا.",
        .renameTake: "إعادة تسمية الجلسة",
        .takeName: "اسم الجلسة",
        .deleteTake: "حذف الجلسة",
        .deleteConfirmation: "سيتم حذف التسجيل وبيانات التحليل نهائيًا.",
        .exportAudio: "تصدير WAV",
        .recordedAt: "سُجلت في %@",
        .duration: "المدة",
        .issues: "الملاحظات",
        .openTake: "فتح المراجعة",
        .sessionSaved: "تم حفظ الجلسة",

        .settingsTitle: "إعدادات التحليل",
        .settingsSubtitle: "اضبط حساسية الرصد حسب أسلوبك وصوتك",
        .strainThreshold: "عتبة الإجهاد الصوتي",
        .strainThresholdHelp: "ارفع العتبة لتقليل التنبيهات، واخفضها لزيادة الحساسية.",
        .rushingSensitivity: "حساسية تسارع الوتيرة",
        .rushingSensitivityHelp: "النسبة التي يجب أن يتجاوزها تسارع الوتيرة قبل وسم المقطع.",
        .thresholdPercent: "العتبة %@",
        .sensitivityPercent: "الحساسية %@",

        .eventPitchInstability: "عدم ثبات النغمة",
        .eventHighNoteStrain: "إجهاد في النغمة العالية",
        .eventVerseEndRushing: "تسارع قبل نهاية المقطع",
        .eventShortBreathPause: "توقف التنفس القصير",
        .eventPitchInstabilityDescription: "ظهرت تذبذبات محسوسة في النغمة أثناء الثبات.",
        .eventHighNoteStrainDescription: "ارتفعت سطوعية الصوت مع زيادة في طاقة الترددات العالية.",
        .eventVerseEndRushingDescription: "تسارع الإيقاع قبل التوقف أكثر من الحد المحدد.",
        .eventShortBreathPauseDescription: "كانت هناك فجوة صمت قصيرة بين عبارة وأخرى.",
        .coachingPitchWobble: "حافظ على ثبات النغمة، وخذ نفسًا أعمق قبل أعلى نغمة.",
        .coachingHighNoteStrain: "خفّض شدة الصوت ووزّع الزخم بلطف عند الارتفاع.",
        .coachingRushing: "أضف وقفة قصيرة قبل نهاية العبارة لتصل إلى نهايتها بهدوء.",
        .coachingBreathPause: "تنفسك قصير هنا؛ خذ نفسًا أهدأ لاستعادة التحكم.",
        .coachingStable: "الأداء متزن. حافظ على هذا الإحساس.",

        .permissionTitle: "يحتاج الميكروفون إلى إذن",
        .permissionDenied: "تم رفض الوصول إلى الميكروفون. فعّله من إعدادات الجهاز لتحليل الصوت.",
        .permissionMessage: "يستخدم التطبيق الميكروفون لحساب النغمة والوتيرة والإجهاد، ولا يغادر تسجيلك جهازك.",
        .grantPermission: "السماح بالميكروفون",
        .openSettings: "فتح الإعدادات",
        .recordingError: "تعذّر بدء التسجيل. تحقق من الميكروفون وحاول مجددًا.",
        .audioEngineError: "تعذّر تشغيل محرك الصوت. أعد فتح التطبيق وجرب مجددًا.",
        .audioRouteChanged: "تغيّر مسار الصوت أثناء التسجيل، لذلك تم إنهاء الالتقاط وحفظه.",
        .audioInterrupted: "تم إيقاف التسجيل مؤقتًا بسبب مقاطعة صوتية.",
        .saveError: "تعذّر حفظ الجلسة.",
        .deleteError: "تعذّر حذف الجلسة.",
        .renameError: "تعذّر تغيير اسم الجلسة.",
        .exportError: "تعذّر تجهيز ملف WAV للمشاركة.",
        .playbackError: "تعذّر تشغيل هذا التسجيل.",

        .accessibilityRecord: "بدء التسجيل",
        .accessibilityPause: "إيقاف التسجيل مؤقتًا",
        .accessibilityResume: "متابعة التسجيل",
        .accessibilityStop: "إنهاء التسجيل",
        .accessibilityIssueMarker: "علامة ملاحظة، اضغط للاستماع",
        .accessibilityWaveform: "الموجة الصوتية، اسحب للبحث",
        .accessibilityLanguageSwitcher: "تغيير اللغة",
        .accessibilitySettings: "فتح الإعدادات",
        .accessibilityLive: "الانتقال إلى التدريب الحي",
        .accessibilityHistory: "الانتقال إلى الجلسات"
    ]

    private static let english: [Key: String] = [
        .appName: "Vocal Performance Coach",
        .live: "Live Session",
        .history: "Sessions",
        .settings: "Settings",
        .close: "Close",
        .cancel: "Cancel",
        .save: "Save",
        .delete: "Delete",
        .rename: "Rename",
        .export: "Export",
        .share: "Share",
        .done: "Done",
        .back: "Back",
        .errorTitle: "Unable to complete the action",
        .language: "Language",
        .coaching: "Coaching",
        .review: "Review",

        .liveTitle: "Live Vocal Coaching",
        .liveSubtitle: "Monitor stability, pace, and vocal strain in real time",
        .liveReadyHint: "Tap Record to begin analyzing your voice",
        .liveRecordingHint: "Sing or recite naturally while pitch and pace are monitored",
        .livePausedHint: "Recording is paused; tap Resume when you are ready",
        .liveNoSignal: "No clear vocal signal yet",
        .liveTapToStart: "Ready to begin",
        .recording: "Recording",
        .paused: "Paused",
        .idle: "Ready",
        .record: "Record",
        .pause: "Pause",
        .resume: "Resume",
        .stop: "Stop",
        .elapsed: "Elapsed",
        .metricPitch: "Pitch",
        .metricPace: "Pace",
        .metricStrain: "Strain",
        .pitchWaiting: "Waiting for pitch",
        .paceWaiting: "Waiting for pace",
        .strainWaiting: "Low",
        .strainLow: "Low",
        .strainModerate: "Moderate",
        .strainHigh: "High",
        .unitHz: "Hz",
        .unitSyllablesPerSecond: "syll/s",
        .unitPercent: "%",
        .unitSeconds: "s",
        .newTakeName: "Take %@",
        .pitchContourTitle: "Pitch Contour & Stability",
        .pitchContourSubtitle: "Last 12 seconds · Time moves left to right",
        .timeDirection: "Time →",
        .liveEventsTitle: "Live observations",
        .noLiveEvents: "No observations yet",

        .reviewTitle: "Performance Review",
        .reviewSubtitle: "Listen to important moments and review your results",
        .scorecardTitle: "Scorecard",
        .scorecardSubtitle: "Analysis summary for this take",
        .pitchStability: "Pitch Stability",
        .strainCount: "Strain Events",
        .pacingConsistency: "Pacing Consistency",
        .averageBreathPause: "Avg. Breath Pause",
        .scoreExcellent: "Excellent",
        .scoreGood: "Good",
        .scoreNeedsAttention: "Needs attention",
        .scoreUnavailable: "No data",
        .noAnalyzedData: "Not enough samples were available for analysis",
        .waveformTitle: "Waveform",
        .waveformSubtitle: "Tap a marker to hear its exact moment",
        .tapIssueMarker: "Tap an issue marker",
        .playbackHint: "Issue clips begin 1.5 seconds early and loop for 4 seconds",
        .play: "Play",
        .pausePlayback: "Pause",
        .stopPlayback: "Stop",
        .issueAt: "At %@",
        .severity: "Severity %@",
        .metricJitter: "Pitch jitter %.0f cents",
        .metricBrightness: "Spectral brightness %.0f%%",
        .metricPaceIncrease: "Pace increase %.0f%%",
        .metricPauseDuration: "Pause %.2f seconds",
        .noIssuesSummary: "No clear performance issues were detected in this take",

        .historyTitle: "Saved Sessions",
        .historySubtitle: "Every take stays privately on this device",
        .emptyHistoryTitle: "No sessions yet",
        .emptyHistoryMessage: "Start a take from the coaching screen and it will appear here.",
        .renameTake: "Rename Session",
        .takeName: "Session name",
        .deleteTake: "Delete Session",
        .deleteConfirmation: "The recording and analysis data will be permanently deleted.",
        .exportAudio: "Export WAV",
        .recordedAt: "Recorded %@",
        .duration: "Duration",
        .issues: "Issues",
        .openTake: "Open Review",
        .sessionSaved: "Session saved",

        .settingsTitle: "Analysis Settings",
        .settingsSubtitle: "Tune detection sensitivity to your voice and performance style",
        .strainThreshold: "Vocal Strain Threshold",
        .strainThresholdHelp: "Raise the threshold for fewer alerts, or lower it for greater sensitivity.",
        .rushingSensitivity: "Pacing Rush Sensitivity",
        .rushingSensitivityHelp: "The pace increase required before a passage is marked as rushing.",
        .thresholdPercent: "Threshold %@",
        .sensitivityPercent: "Sensitivity %@",

        .eventPitchInstability: "Pitch Instability",
        .eventHighNoteStrain: "High-Note Strain",
        .eventVerseEndRushing: "End-of-Phrase Rushing",
        .eventShortBreathPause: "Short Breath Pause",
        .eventPitchInstabilityDescription: "Noticeable pitch wobble appeared while holding the note.",
        .eventHighNoteStrainDescription: "Vocal brightness increased together with pitch and energy.",
        .eventVerseEndRushingDescription: "Pace accelerated before the pause beyond your sensitivity.",
        .eventShortBreathPauseDescription: "A short silence separated one phrase from the next.",
        .coachingPitchWobble: "Keep the pitch steady and take a deeper breath before a high note.",
        .coachingHighNoteStrain: "Soften the onset and distribute the energy gently as you rise.",
        .coachingRushing: "Leave a small pause before the phrase ending so it can land calmly.",
        .coachingBreathPause: "This breath was short; take a calmer inhale to regain control.",
        .coachingStable: "Your delivery is balanced. Keep this sense of control",

        .permissionTitle: "Microphone Access Required",
        .permissionDenied: "Microphone access was denied. Enable it in Settings to analyze your voice.",
        .permissionMessage: "The app uses the microphone to measure pitch, pace, and strain. Your recording stays on this device.",
        .grantPermission: "Allow Microphone",
        .openSettings: "Open Settings",
        .recordingError: "Recording could not start. Check the microphone and try again.",
        .audioEngineError: "The audio engine could not start. Reopen the app and try again.",
        .audioRouteChanged: "The audio route changed while recording, so the take was ended and saved.",
        .audioInterrupted: "Recording was paused because the audio session was interrupted.",
        .saveError: "The session could not be saved.",
        .deleteError: "The session could not be deleted.",
        .renameError: "The session name could not be changed.",
        .exportError: "The WAV file could not be prepared for sharing.",
        .playbackError: "This recording could not be played.",

        .accessibilityRecord: "Start recording",
        .accessibilityPause: "Pause recording",
        .accessibilityResume: "Resume recording",
        .accessibilityStop: "Stop recording",
        .accessibilityIssueMarker: "Issue marker; tap to listen",
        .accessibilityWaveform: "Waveform; drag to seek",
        .accessibilityLanguageSwitcher: "Change language",
        .accessibilitySettings: "Open settings",
        .accessibilityLive: "Go to live coaching",
        .accessibilityHistory: "Go to saved sessions"
    ]

    private static let german: [Key: String] = [
        .appName: "Vocal Performance Coach",
        .live: "Live-Sitzung",
        .history: "Sitzungen",
        .settings: "Einstellungen",
        .close: "Schließen",
        .cancel: "Abbrechen",
        .save: "Speichern",
        .delete: "Löschen",
        .rename: "Umbenennen",
        .export: "Exportieren",
        .share: "Teilen",
        .done: "Fertig",
        .back: "Zurück",
        .errorTitle: "Aktion konnte nicht abgeschlossen werden",
        .language: "Sprache",
        .coaching: "Coaching",
        .review: "Überblick",

        .liveTitle: "Live-Vocalcoaching",
        .liveSubtitle: "Stabilität, Tempo und Stimmbelastung live verfolgen",
        .liveReadyHint: "Tippen Sie auf Aufnehmen, um Ihre Stimme zu analysieren",
        .liveRecordingHint: "Singen oder sprechen Sie natürlich, während Tonhöhe und Tempo erfasst werden",
        .livePausedHint: "Die Aufnahme pausiert; tippen Sie auf Fortsetzen, wenn Sie bereit sind",
        .liveNoSignal: "Noch kein klares StimmSignal",
        .liveTapToStart: "Bereit zum Start",
        .recording: "Aufnahme läuft",
        .paused: "Pausiert",
        .idle: "Bereit",
        .record: "Aufnehmen",
        .pause: "Pause",
        .resume: "Fortsetzen",
        .stop: "Stoppen",
        .elapsed: "Dauer",
        .metricPitch: "Tonhöhe",
        .metricPace: "Tempo",
        .metricStrain: "Belastung",
        .pitchWaiting: "Warten auf Tonhöhe",
        .paceWaiting: "Warten auf Tempo",
        .strainWaiting: "Niedrig",
        .strainLow: "Niedrig",
        .strainModerate: "Mittel",
        .strainHigh: "Hoch",
        .unitHz: "Hz",
        .unitSyllablesPerSecond: "Silben/s",
        .unitPercent: "%",
        .unitSeconds: "s",
        .newTakeName: "Aufnahme %@",
        .pitchContourTitle: "Tonhöhenkurve & Stabilität",
        .pitchContourSubtitle: "Letzte 12 Sekunden · Zeit verläuft von links nach rechts",
        .timeDirection: "Zeit →",
        .liveEventsTitle: "Live-Beobachtungen",
        .noLiveEvents: "Noch keine Beobachtungen",

        .reviewTitle: "Leistungsüberblick",
        .reviewSubtitle: "Wichtige Stellen anhören und das Ergebnis prüfen",
        .scorecardTitle: "Bewertung",
        .scorecardSubtitle: "Analysezusammenfassung dieser Aufnahme",
        .pitchStability: "Tonhöhenstabilität",
        .strainCount: "Belastungsereignisse",
        .pacingConsistency: "Tempokonstanz",
        .averageBreathPause: "Ø Atempause",
        .scoreExcellent: "Ausgezeichnet",
        .scoreGood: "Gut",
        .scoreNeedsAttention: "Aufmerksamkeit nötig",
        .scoreUnavailable: "Keine Daten",
        .noAnalyzedData: "Zu wenige Samples für eine Analyse",
        .waveformTitle: "Wellenform",
        .waveformSubtitle: "Tippen Sie auf eine Markierung, um die Stelle zu hören",
        .tapIssueMarker: "Auf eine Markierung tippen",
        .playbackHint: "Problemclips beginnen 1,5 Sekunden früher und wiederholen sich 4 Sekunden lang",
        .play: "Abspielen",
        .pausePlayback: "Pause",
        .stopPlayback: "Stopp",
        .issueAt: "Bei %@",
        .severity: "Schweregrad %@",
        .metricJitter: "Tonhöhen-Jitter %.0f Cent",
        .metricBrightness: "Spektrale Helligkeit %.0f%%",
        .metricPaceIncrease: "Tempobeschleunigung %.0f%%",
        .metricPauseDuration: "Pause %.2f Sekunden",
        .noIssuesSummary: "In dieser Aufnahme wurden keine klaren Leistungsprobleme erkannt",

        .historyTitle: "Gespeicherte Sitzungen",
        .historySubtitle: "Jede Aufnahme bleibt privat auf diesem Gerät",
        .emptyHistoryTitle: "Noch keine Sitzungen",
        .emptyHistoryMessage: "Starten Sie eine Aufnahme im Coaching und sie erscheint hier.",
        .renameTake: "Sitzung umbenennen",
        .takeName: "Name der Sitzung",
        .deleteTake: "Sitzung löschen",
        .deleteConfirmation: "Aufnahme und Analysedaten werden endgültig gelöscht.",
        .exportAudio: "WAV exportieren",
        .recordedAt: "Aufgenommen %@",
        .duration: "Dauer",
        .issues: "Hinweise",
        .openTake: "Überblick öffnen",
        .sessionSaved: "Sitzung gespeichert",

        .settingsTitle: "Analyse-Einstellungen",
        .settingsSubtitle: "Passen Sie die Erkennungsempfindlichkeit an Ihre Stimme an",
        .strainThreshold: "Schwelle für Stimmbelastung",
        .strainThresholdHelp: "Eine höhere Schwelle meldet weniger, eine niedrigere Schwelle reagiert empfindlicher.",
        .rushingSensitivity: "Empfindlichkeit für Tempodruck",
        .rushingSensitivityHelp: "Der Tempozuwachs, ab dem eine Passage als beschleunigt markiert wird.",
        .thresholdPercent: "Schwelle %@",
        .sensitivityPercent: "Empfindlichkeit %@",

        .eventPitchInstability: "Tonhöheninstabilität",
        .eventHighNoteStrain: "Belastung bei hohen Tönen",
        .eventVerseEndRushing: "Beschleunigung am Phrasenende",
        .eventShortBreathPause: "Kurze Atempause",
        .eventPitchInstabilityDescription: "Beim Halten des Tons trat eine spürbare Tonhöhenschwankung auf.",
        .eventHighNoteStrainDescription: "Mit Tonhöhe und Energie stieg auch die spektrale Helligkeit.",
        .eventVerseEndRushingDescription: "Das Tempo beschleunigte sich vor der Pause über den eingestellten Wert hinaus.",
        .eventShortBreathPauseDescription: "Eine kurze Stille trennte zwei Phrasen voneinander.",
        .coachingPitchWobble: "Halten Sie die Tonhöhe stabil und atmen Sie vor hohen Tönen tiefer ein.",
        .coachingHighNoteStrain: "Beginnen Sie weicher und verteilen Sie die Energie beim Aufstieg sanft.",
        .coachingRushing: "Lassen Sie vor dem Phrasenende eine kleine Pause, damit es ruhig landet.",
        .coachingBreathPause: "Dieser Atem war kurz; holen Sie ruhiger Luft für mehr Kontrolle.",
        .coachingStable: "Ihr Vortrag ist ausgewogen. Behalten Sie dieses Gefühl bei",

        .permissionTitle: "Mikrofonzugriff erforderlich",
        .permissionDenied: "Der Mikrofonzugriff wurde verweigert. Aktivieren Sie ihn in den Einstellungen.",
        .permissionMessage: "Die App misst Tonhöhe, Tempo und Belastung über das Mikrofon. Die Aufnahme bleibt auf diesem Gerät.",
        .grantPermission: "Mikrofon erlauben",
        .openSettings: "Einstellungen öffnen",
        .recordingError: "Die Aufnahme konnte nicht starten. Prüfen Sie das Mikrofon und versuchen Sie es erneut.",
        .audioEngineError: "Die Audio-Engine konnte nicht starten. Öffnen Sie die App erneut.",
        .audioRouteChanged: "Der Audiopfad hat sich während der Aufnahme geändert, daher wurde die Aufnahme beendet und gespeichert.",
        .audioInterrupted: "Die Aufnahme wurde pausiert, weil die Audio-Sitzung unterbrochen wurde.",
        .saveError: "Die Sitzung konnte nicht gespeichert werden.",
        .deleteError: "Die Sitzung konnte nicht gelöscht werden.",
        .renameError: "Der Name der Sitzung konnte nicht geändert werden.",
        .exportError: "Die WAV-Datei konnte nicht für die Freigabe vorbereitet werden.",
        .playbackError: "Diese Aufnahme konnte nicht abgespielt werden.",

        .accessibilityRecord: "Aufnahme starten",
        .accessibilityPause: "Aufnahme pausieren",
        .accessibilityResume: "Aufnahme fortsetzen",
        .accessibilityStop: "Aufnahme beenden",
        .accessibilityIssueMarker: "Problem-Markierung; zum Anhören tippen",
        .accessibilityWaveform: "Wellenform; zum Suchen ziehen",
        .accessibilityLanguageSwitcher: "Sprache ändern",
        .accessibilitySettings: "Einstellungen öffnen",
        .accessibilityLive: "Zum Live-Coaching",
        .accessibilityHistory: "Zu den gespeicherten Sitzungen"
    ]

    static func text(_ key: Key, language: AppLanguage) -> String {
        switch language {
        case .arabic: arabic[key] ?? key.rawValue
        case .english: english[key] ?? arabic[key] ?? key.rawValue
        case .german: german[key] ?? arabic[key] ?? key.rawValue
        }
    }

    static func format(_ key: Key, language: AppLanguage, arguments: [CVarArg]) -> String {
        String(
            format: text(key, language: language),
            locale: language.locale,
            arguments: arguments
        )
    }
}

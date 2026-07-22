import ObjectiveC
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english = "en"
    case chinese = "zh-Hans"
    case japanese = "ja"
    case korean = "ko"
    case spanish = "es"

    var id: String { rawValue }

    /// Native endonym so each language always renders correctly in the picker.
    var displayName: String {
        switch self {
        case .system: return L10n.langSystem
        case .english: return "English"
        case .chinese: return "简体中文"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .spanish: return "Español"
        }
    }

    var locale: Locale? {
        switch self {
        case .system: return nil
        default: return Locale(identifier: rawValue)
        }
    }
}

@MainActor
final class LanguageManager: ObservableObject {
    @AppStorage("app_language") private var storedLanguage = AppLanguage.system.rawValue

    init() {
        let lang = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "app_language") ?? AppLanguage.system.rawValue) ?? .system
        Bundle.setLanguage(lang == .system ? nil : lang.rawValue)
    }

    var currentLanguage: AppLanguage {
        get { AppLanguage(rawValue: storedLanguage) ?? .system }
        set {
            storedLanguage = newValue.rawValue
            objectWillChange.send()
            Bundle.setLanguage(newValue == .system ? nil : newValue.rawValue)
        }
    }

    var locale: Locale {
        if let lang = currentLanguage.locale {
            return lang
        }
        return Locale.current
    }
}

private var bundleKey: UInt8 = 0

extension Bundle {
    static func setLanguage(_ language: String?) {
        objc_setAssociatedObject(
            Bundle.main,
            &bundleKey,
            language,
            .OBJC_ASSOCIATION_RETAIN_NONATOMIC
        )
    }

    static var localized: Bundle {
        if let lang = objc_getAssociatedObject(Bundle.main, &bundleKey) as? String {
            return bundle(for: lang)
        }
        if let systemLang = resolvedSystemLanguage() {
            return bundle(for: systemLang)
        }
        return .main
    }

    private static func resolvedSystemLanguage() -> String? {
        for preferred in Locale.preferredLanguages {
            if preferred.hasPrefix("zh") { return "zh-Hans" }
            if preferred.hasPrefix("ja") { return "ja" }
            if preferred.hasPrefix("ko") { return "ko" }
            if preferred.hasPrefix("es") { return "es" }
            if preferred.hasPrefix("en") { return "en" }
        }
        return nil
    }

    private static func bundle(for lang: String) -> Bundle {
        if let path = Bundle.main.path(forResource: lang, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return .main
    }
}

enum L10n {
    static func tr(_ key: String) -> String {
        NSLocalizedString(key, bundle: Bundle.localized, comment: "")
    }

    static var appName: String { tr("app_name") }
    static var langSystem: String { tr("lang_system") }
    static var langEnglish: String { tr("lang_english") }
    static var langChinese: String { tr("lang_chinese") }
    static var langJapanese: String { tr("lang_japanese") }
    static var langKorean: String { tr("lang_korean") }
    static var langSpanish: String { tr("lang_spanish") }
    static var tabCapture: String { tr("tab_capture") }
    static var tabLibrary: String { tr("tab_library") }
    static var tabMixer: String { tr("tab_mixer") }
    static var tabExport: String { tr("tab_export") }
    static var captureTitle: String { tr("capture_title") }
    static var captureSubtitle: String { tr("capture_subtitle") }
    static var record: String { tr("record") }
    static var stop: String { tr("stop") }
    static var bpm: String { tr("bpm") }
    static var sensitivity: String { tr("sensitivity") }
    static var soundPack: String { tr("sound_pack") }
    static var sensorQuality: String { tr("sensor_quality") }
    static var saveClip: String { tr("save_clip") }
    static var clipTitle: String { tr("clip_title") }
    static var sourceTag: String { tr("source_tag") }
    static var libraryTitle: String { tr("library_title") }
    static var librarySubtitle: String { tr("library_subtitle") }
    static var searchPlaceholder: String { tr("search_placeholder") }
    static var filterAll: String { tr("filter_all") }
    static var filterSlow: String { tr("filter_slow") }
    static var filterMedium: String { tr("filter_medium") }
    static var filterFast: String { tr("filter_fast") }
    static var recentCaptures: String { tr("recent_captures") }
    static var session: String { tr("session") }
    static var recReady: String { tr("rec_ready") }
    static var recording: String { tr("recording") }
    static var artist: String { tr("artist") }
    static var tags: String { tr("tags") }
    static var trackDetails: String { tr("track_details") }
    static var previewStereo: String { tr("preview_stereo") }
    static var synced: String { tr("synced") }
    static var addToMixer: String { tr("add_to_mixer") }
    static var quantizeOn: String { tr("quantize_on") }
    static var subtle: String { tr("subtle") }
    static var balanced: String { tr("balanced") }
    static var aggressive: String { tr("aggressive") }
    static var liveSession: String { tr("live_session") }
    static var clipsCount: String { tr("clips_count") }
    static var noClips: String { tr("no_clips") }
    static var mixerTitle: String { tr("mixer_title") }
    static var addTrack: String { tr("add_track") }
    static var play: String { tr("play") }
    static var pause: String { tr("pause") }
    static var loop: String { tr("loop") }
    static var volume: String { tr("volume") }
    static var pan: String { tr("pan") }
    static var exportTitle: String { tr("export_title") }
    static var exportSubtitle: String { tr("export_subtitle") }
    static var trackTitle: String { tr("track_title") }
    static var exportFormat: String { tr("export_format") }
    static var share: String { tr("share") }
    static var exportButton: String { tr("export_button") }
    static var exportSuccess: String { tr("export_success") }
    static var settings: String { tr("settings") }
    static var language: String { tr("language") }
    static var soundKick: String { tr("sound_kick") }
    static var soundSnare: String { tr("sound_snare") }
    static var soundHihat: String { tr("sound_hihat") }
    static var soundSynth: String { tr("sound_synth") }
    static var formatVideo: String { tr("format_video") }
    static var ratingTitle: String { tr("rating_title") }
    static var ratingMessage: String { tr("rating_message") }
    static var ratingRate: String { tr("rating_rate") }
    static var ratingLater: String { tr("rating_later") }
    static var ratingNever: String { tr("rating_never") }
    static var delete: String { tr("delete") }
    static var cancel: String { tr("cancel") }
    static var save: String { tr("save") }
    static var rename: String { tr("rename") }
    static var defaultMixName: String { tr("default_mix_name") }
    static var createMix: String { tr("create_mix") }
    static var newMix: String { tr("new_mix") }
    static var mixName: String { tr("mix_name") }
    static var selectMix: String { tr("select_mix") }
    static var selectClip: String { tr("select_clip") }
    static var bars: String { tr("bars") }
    static var tracks: String { tr("tracks") }
    static var preview: String { tr("preview") }
    static var importAudio: String { tr("import_audio") }
    static var motionPermission: String { tr("motion_permission") }
    static var enableMotion: String { tr("enable_motion") }
    static var introTitle: String { tr("intro_title") }
    static var introSubtitle: String { tr("intro_subtitle") }
    static var introTagline: String { tr("intro_tagline") }
    static var introHowItWorks: String { tr("intro_how_it_works") }
    static var introFeatureCapture: String { tr("intro_feature_capture") }
    static var introFeatureCaptureDesc: String { tr("intro_feature_capture_desc") }
    static var introFeatureMix: String { tr("intro_feature_mix") }
    static var introFeatureMixDesc: String { tr("intro_feature_mix_desc") }
    static var introFeatureExport: String { tr("intro_feature_export") }
    static var introFeatureExportDesc: String { tr("intro_feature_export_desc") }
    static var introGetStarted: String { tr("intro_get_started") }
}

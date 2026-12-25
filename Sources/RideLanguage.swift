import Cocoa
import ObjectiveC

/// English for a game written in Spanish. Text is translated where it reaches the screen (drawn text, AppKit labels, buttons,
/// menus, tooltips, accessibility strings), so the code keeps its Spanish literals and nothing is translated twice.
/// Strings are rebuilt from known fragments, which also covers strings with numbers inside; regex rules reorder the few that need it.
enum RideLanguage {
    /// "auto" follows the system language (Spanish stays Spanish, everything else gets English), or "es" / "en".
    static let preferenceKey = "language"
    private(set) static var english = false
    private static var cache = [String: String]()
    private static var fragments: [(String, String)] = []
    private static var rules: [(NSRegularExpression, String)] = []

    static func configure(preference: String, systemLanguage: String? = Locale.preferredLanguages.first) {
        let wantsEnglish: Bool
        switch preference {
        case "en": wantsEnglish = true
        case "es": wantsEnglish = false
        default: wantsEnglish = !(systemLanguage ?? "es").lowercased().hasPrefix("es")
        }
        english = wantsEnglish; cache.removeAll()
        guard wantsEnglish, fragments.isEmpty else { return }
        // The text has its numbers converted before matching, so the Spanish keys need the same.
        fragments = RideStringsEN.pairs.map { (englishNumbers($0.0), $0.1) }.sorted { $0.0.count > $1.0.count }
        rules = (RideStringsEN.rules).compactMap { (pattern, template) in (try? NSRegularExpression(pattern: pattern)).map { ($0, template) } }
        installHooks()
    }
    static func resolvedPreference(_ defaults: UserDefaults = .standard) -> String { defaults.string(forKey: preferenceKey) ?? "auto" }

    /// Number formats: 1.200 -> 1,200 and 0,25 -> 0.25.
    private static func englishNumbers(_ text: String) -> String {
        let thousands = text.replacingOccurrences(of: #"(\d)\.(\d{3})(?!\d)"#, with: "$1,$2", options: .regularExpression)
        // Only one or two digits after the comma, so a thousands separator already translated survives a second pass.
        return thousands.replacingOccurrences(of: #"(\d),(\d{1,2})(?!\d)"#, with: "$1.$2", options: .regularExpression)
    }

    /// Translated text, or the same text when the game is in Spanish.
    static func tr(_ text: String) -> String {
        guard english, text.count > 1 else { return text }
        if let hit = cache[text] { return hit }
        var out = text
        out = englishNumbers(out)
        for (regex, template) in rules { out = regex.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: template) }
        // Whole words only: «Valle» must not match again inside an already translated «Valley».
        for (es, en) in fragments where out.contains(es) { out = replaceWords(es, en, in: out) }
        if cache.count > 4000 { cache.removeAll() }
        cache[text] = out
        return out
    }

    private static func replaceWords(_ es: String, _ en: String, in text: String) -> String {
        var out = text, from = out.startIndex
        while let found = out.range(of: es, range: from..<out.endIndex) {
            let cutBefore = es.first?.isLetter == true && found.lowerBound > out.startIndex && out[out.index(before: found.lowerBound)].isLetter
            let cutAfter = es.last?.isLetter == true && found.upperBound < out.endIndex && out[found.upperBound].isLetter
            if cutBefore || cutAfter { from = out.index(after: found.lowerBound); continue }
            let offset = out.distance(from: out.startIndex, to: found.lowerBound)
            out.replaceSubrange(found, with: en)
            from = out.index(out.startIndex, offsetBy: offset + en.count)
        }
        return out
    }

    /// Spanish markers left in a string: accented letters, inverted marks, or common Spanish words. Used by the audit.
    static func looksSpanish(_ text: String) -> Bool {
        if text.range(of: "[áéíóúñ¡¿Á-ÚÑ]", options: .regularExpression) != nil { return true }
        let words = ["el", "la", "los", "las", "de", "del", "con", "sin", "para", "por", "una", "un", "que", "tu", "tus", "se", "al", "en", "y", "o", "más", "ruta", "rueda", "moto", "monedas", "puntos", "metros"]
        let tokens = text.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
        return tokens.contains { words.contains($0) && $0.count > 2 }
    }

    // MARK: AppKit hooks
    private static func swap(_ cls: AnyClass, _ original: String, _ replacement: String, meta: Bool = false) {
        let target: AnyClass? = meta ? object_getClass(cls) : cls
        guard let target, let a = (meta ? class_getClassMethod(cls, Selector(original)) : class_getInstanceMethod(cls, Selector(original))),
              let b = (meta ? class_getClassMethod(cls, Selector(replacement)) : class_getInstanceMethod(cls, Selector(replacement))) else { return }
        // A class that only inherits the method gets its own copy: exchanging the inherited one would also change the
        // superclass, and its other subclasses (the panel of an NSAlert) would not know the replacement.
        if class_addMethod(target, Selector(original), method_getImplementation(b), method_getTypeEncoding(b)) {
            class_replaceMethod(target, Selector(replacement), method_getImplementation(a), method_getTypeEncoding(a))
        } else { method_exchangeImplementations(a, b) }
    }
    private static func installHooks() {
        swap(NSTextField.self, "setStringValue:", "ride_setStringValue:")
        swap(NSTextField.self, "labelWithString:", "ride_labelWithString:", meta: true)
        swap(NSTextField.self, "wrappingLabelWithString:", "ride_wrappingLabelWithString:", meta: true)
        swap(NSButton.self, "setTitle:", "ride_setTitle:")
        swap(NSButton.self, "setAlternateTitle:", "ride_setAlternateTitle:")
        swap(NSButton.self, "buttonWithTitle:target:action:", "ride_buttonWithTitle:target:action:", meta: true)
        swap(NSButton.self, "checkboxWithTitle:target:action:", "ride_checkboxWithTitle:target:action:", meta: true)
        swap(NSMenuItem.self, "setTitle:", "ride_setMenuTitle:")
        swap(NSMenuItem.self, "initWithTitle:action:keyEquivalent:", "ride_initWithTitle:action:keyEquivalent:")
        swap(NSMenu.self, "setTitle:", "ride_setMenuTitle:")
        swap(NSWindow.self, "setTitle:", "ride_setWindowTitle:")
        swap(NSView.self, "setToolTip:", "ride_setToolTip:")
        swap(NSView.self, "setAccessibilityLabel:", "ride_setAccessibilityLabel:")
        swap(NSView.self, "setAccessibilityHelp:", "ride_setAccessibilityHelp:")
        swap(NSView.self, "setAccessibilityValue:", "ride_setAccessibilityValue:")
        swap(NSAlert.self, "setMessageText:", "ride_setMessageText:")
        swap(NSAlert.self, "setInformativeText:", "ride_setInformativeText:")
        swap(NSAlert.self, "addButtonWithTitle:", "ride_addButtonWithTitle:")
        swap(NSToolbarItem.self, "setLabel:", "ride_setLabel:")
        swap(NSToolbarItem.self, "setPaletteLabel:", "ride_setPaletteLabel:")
    }
}

extension NSTextField {
    @objc dynamic func ride_setStringValue(_ v: String) { ride_setStringValue(RideLanguage.tr(v)) }
    @objc dynamic class func ride_labelWithString(_ s: String) -> NSTextField { ride_labelWithString(RideLanguage.tr(s)) }
    @objc dynamic class func ride_wrappingLabelWithString(_ s: String) -> NSTextField { ride_wrappingLabelWithString(RideLanguage.tr(s)) }
}
extension NSButton {
    @objc dynamic func ride_setTitle(_ v: String) { ride_setTitle(RideLanguage.tr(v)) }
    @objc dynamic func ride_setAlternateTitle(_ v: String) { ride_setAlternateTitle(RideLanguage.tr(v)) }
    @objc dynamic class func ride_buttonWithTitle(_ t: String, target: Any?, action: Selector?) -> NSButton { ride_buttonWithTitle(RideLanguage.tr(t), target: target, action: action) }
    @objc dynamic class func ride_checkboxWithTitle(_ t: String, target: Any?, action: Selector?) -> NSButton { ride_checkboxWithTitle(RideLanguage.tr(t), target: target, action: action) }
}
extension NSMenuItem {
    @objc dynamic func ride_setMenuTitle(_ v: String) { ride_setMenuTitle(RideLanguage.tr(v)) }
    @objc dynamic func ride_initWithTitle(_ t: String, action: Selector?, keyEquivalent k: String) -> NSMenuItem { ride_initWithTitle(RideLanguage.tr(t), action: action, keyEquivalent: k) }
}
extension NSMenu { @objc dynamic func ride_setMenuTitle(_ v: String) { ride_setMenuTitle(RideLanguage.tr(v)) } }
extension NSWindow { @objc dynamic func ride_setWindowTitle(_ v: String) { ride_setWindowTitle(RideLanguage.tr(v)) } }
extension NSView {
    @objc dynamic func ride_setToolTip(_ v: String?) { ride_setToolTip(v.map(RideLanguage.tr)) }
    @objc dynamic func ride_setAccessibilityLabel(_ v: String?) { ride_setAccessibilityLabel(v.map(RideLanguage.tr)) }
    @objc dynamic func ride_setAccessibilityHelp(_ v: String?) { ride_setAccessibilityHelp(v.map(RideLanguage.tr)) }
    @objc dynamic func ride_setAccessibilityValue(_ v: Any?) { ride_setAccessibilityValue((v as? String).map { RideLanguage.tr($0) } ?? v) }
}
extension NSAlert {
    @objc dynamic func ride_setMessageText(_ v: String) { ride_setMessageText(RideLanguage.tr(v)) }
    @objc dynamic func ride_setInformativeText(_ v: String) { ride_setInformativeText(RideLanguage.tr(v)) }
    @objc dynamic func ride_addButtonWithTitle(_ v: String) -> NSButton { ride_addButtonWithTitle(RideLanguage.tr(v)) }
}
extension NSToolbarItem {
    @objc dynamic func ride_setLabel(_ v: String) { ride_setLabel(RideLanguage.tr(v)) }
    @objc dynamic func ride_setPaletteLabel(_ v: String) { ride_setPaletteLabel(RideLanguage.tr(v)) }
}

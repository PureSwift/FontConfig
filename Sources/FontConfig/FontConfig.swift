//
//  FontConfig.swift
//  FontConfig
//
//  Created by Alsey Coleman Miller on 12/14/24.
//

import CFontConfig

public final class FontConfiguration {
    
    internal let internalPointer: OpaquePointer // FcConfig
    
    // MARK: Initialization
    
    deinit {
        FcConfigDestroy(internalPointer)
    }
    
    public init() {
        self.internalPointer = FcConfigCreate()
    }
    
    internal init(_ pointer: OpaquePointer) {
        self.internalPointer = pointer
    }
    
    /// The process's current configuration. Each value holds a reference
    /// of its own, so letting it go leaves the configuration in place.
    public static var current: FontConfiguration {
        get {
            self.init(FcConfigReference(nil))
        }
        set {
            // The process takes a reference of its own.
            FcConfigSetCurrent(newValue.internalPointer)
        }
    }
    
    // MARK: Methods
    
    public func withUnsafePointer<R, E>(_ body: (OpaquePointer) throws(E) -> R) throws(E) -> R where E: Error {
        try body(internalPointer)
    }
    
    public func substitute(pattern: Pattern, with otherPattern: Pattern? = nil, kind: FcMatchKind) -> Bool {
        FcConfigSubstituteWithPat(internalPointer, pattern.internalPointer, otherPattern?.internalPointer, kind) != 0
    }
    
    /// Finds the font in sets most closely matching pattern and returns the result of FcFontRenderPrepare for that font and the provided pattern.
    /// This function should be called only after FcConfigSubstitute and FcDefaultSubstitute have been called for p; otherwise the results will not be correct.
    public func match(_ pattern: Pattern) -> Pattern? {
        var result = FcResult(0)
        let resultPattern = FcFontMatch(internalPointer, pattern.internalPointer, &result)
        guard result == FcResultMatch else {
            return nil
        }
        guard let resultPattern else {
            return nil
        }
        return Pattern(resultPattern)
    }

    // MARK: Fonts

    /// The fonts the configuration knows of that match a pattern, each
    /// with the values of the keys asked for. An empty pattern matches
    /// every font.
    ///
    /// - Parameters:
    ///   - pattern: What the fonts must have.
    ///   - keys: The values to give for each font. Fonts that differ only
    ///     in keys that aren't asked for are given once.
    public func fonts(matching pattern: Pattern = Pattern(), keys: [Pattern.Key]) -> [Pattern] {
        guard let objects = FcObjectSetCreate() else {
            return []
        }
        defer { FcObjectSetDestroy(objects) }
        for key in keys {
            guard FcObjectSetAdd(objects, key.rawValue) != 0 else {
                return []
            }
        }
        guard let set = FcFontList(internalPointer, pattern.internalPointer, objects) else {
            return []
        }
        defer { FcFontSetDestroy(set) }
        return Pattern.patterns(in: set)
    }

    /// The faces in a font file, as fontconfig would list them once the
    /// file were installed: one for each face of a collection, and one for
    /// each named instance of a variable font. Empty when the file can't be
    /// read as a font.
    ///
    /// The file needn't be installed, and isn't added to the configuration.
    public static func faces(inFile path: String) -> [Pattern] {
        guard let set = FcFontSetCreate() else {
            return []
        }
        defer { FcFontSetDestroy(set) }
        var count: Int32 = 0
        // An ID of -1 asks for every face and every named instance.
        _ = FcFreeTypeQueryAll(path, UInt32.max, nil, &count, set)
        return Pattern.patterns(in: set)
    }

    /// Adds a font file to the configuration's fonts for the application,
    /// so it can be listed and matched without being installed. Returns
    /// whether the file could be added.
    @discardableResult
    public func addApplicationFont(file path: String) -> Bool {
        FcConfigAppFontAddFile(internalPointer, path) != 0
    }

    /// Adds the font files in a directory, and those in its directories,
    /// to the configuration's fonts for the application. Returns whether
    /// the directory could be read.
    @discardableResult
    public func addApplicationFonts(directory path: String) -> Bool {
        FcConfigAppFontAddDir(internalPointer, path) != 0
    }

    /// Removes the fonts added for the application.
    public func removeApplicationFonts() {
        FcConfigAppFontClear(internalPointer)
    }

    // MARK: Changes

    /// Whether the configuration's files and font directories are as they
    /// were when it was read, so the fonts it lists are still all there are.
    public var isUpToDate: Bool {
        FcConfigUptoDate(internalPointer) != 0
    }

    /// Reads the fonts again, where the configuration's files or font
    /// directories have changed since it was read, as they do once a font
    /// is installed or removed. The current configuration is replaced by
    /// one read anew, so a value got from `current` before keeps the old
    /// one. Returns false when the new configuration couldn't be read, and
    /// the old one is kept.
    ///
    /// fontconfig looks for changes only once its rescan interval has
    /// passed, 30 seconds unless it's configured otherwise, and does
    /// nothing before then. To see a font just installed, call `reload()`.
    @discardableResult
    public static func bringUpToDate() -> Bool {
        FcInitBringUptoDate() != 0
    }

    /// Reads the configuration and the fonts again at once, whether or not
    /// anything is known to have changed. Like `bringUpToDate()`, it
    /// replaces the current configuration, and returns false and keeps the
    /// old one when the new one couldn't be read. Fonts added for the
    /// application aren't in the new configuration.
    @discardableResult
    public static func reload() -> Bool {
        FcInitReinitialize() != 0
    }
}

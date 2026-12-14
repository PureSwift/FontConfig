//
//  Pattern.swift
//  FontConfig
//
//  Created by Alsey Coleman Miller on 12/13/24.
//

import CFontConfig

/// FontConfig Pattern
public final class Pattern {
    
    // MARK: - Properties
    
    internal let internalPointer: OpaquePointer
    
    // MARK: - Initialization
    
    deinit {
        FcPatternDestroy(internalPointer)
    }
    
    internal init(_ pointer: OpaquePointer) {
        self.internalPointer = pointer
    }
    
    public init() {
        self.internalPointer = FcPatternCreate()
    }
    
    public init?(name: String) {
        guard let pointer = FcNameParse(name) else {
            return nil
        }
        self.internalPointer = pointer
    }
    
    // MARK: - Methods
    
    public func withUnsafePointer<R, E>(_ body: (OpaquePointer) throws(E) -> R) throws(E) -> R where E: Error {
        try body(internalPointer)
    }
    
    /**
     Perform default substitutions in a pattern
        
     Supplies default values for underspecified font patterns:
     - Patterns without a specified style or weight are set to Medium

     - Patterns without a specified style or slant are set to Roman

     - Patterns without a specified pixel size are given one computed from any specified point size (default 12), dpi (default 75) and scale (default 1).
     */
    public func defaultSubstitutions() {
        FcDefaultSubstitute(internalPointer)
    }
    
    @discardableResult
    public func setString(_ value: String, for key: Key) -> Bool {
        FcPatternAddString(internalPointer, key.rawValue, value) != 0
    }
    
    /// Removes the value associated with the property 'object' at position 'id', returning whether the property existed and had a value at that position or not.
    @discardableResult
    public func remove(_ key: Key, at position: Int32 = 0) -> Bool {
        FcPatternRemove(internalPointer, key.rawValue, position) != 0
    }
    
    @discardableResult
    public func string(for key: Key, at position: Int32 = 0) -> String? {
        var cString: UnsafeMutablePointer<UInt8>?
        guard FcPatternGetString(internalPointer, key.rawValue, position, &cString) == FcResultMatch else {
            return nil
        }
        return String(cString: cString!)
    }
    
    @discardableResult
    public func setInteger(_ value: Int32, for key: Key) -> Bool {
        FcPatternAddInteger(internalPointer, key.rawValue, value) != 0
    }
    
    @discardableResult
    public func integer(for key: Key, at position: Int32 = 0) -> Int32? {
        var intValue: Int32 = 0
        guard FcPatternGetInteger(internalPointer, key.rawValue, position, &intValue) == FcResultMatch else {
            return nil
        }
        return intValue
    }

    /// Every value of a key that is a string, in order: a font's family in
    /// each language it's named in, for one.
    public func strings(for key: Key) -> [String] {
        var values: [String] = []
        var position: Int32 = 0
        while let value = string(for: key, at: position) {
            values.append(value)
            position += 1
        }
        return values
    }

    public func bool(for key: Key, at position: Int32 = 0) -> Bool? {
        var value: FcBool = 0
        guard FcPatternGetBool(internalPointer, key.rawValue, position, &value) == FcResultMatch else {
            return nil
        }
        return value != 0
    }

    /// A number, from a value that's a double or an integer.
    public func double(for key: Key, at position: Int32 = 0) -> Double? {
        var value: Double = 0
        guard FcPatternGetDouble(internalPointer, key.rawValue, position, &value) == FcResultMatch else {
            return nil
        }
        return value
    }

    /// A range of numbers, as a variable font gives for its weight, width
    /// and size.
    public func range(for key: Key, at position: Int32 = 0) -> ClosedRange<Double>? {
        var range: OpaquePointer?
        guard FcPatternGetRange(internalPointer, key.rawValue, position, &range) == FcResultMatch,
              let range else {
            return nil
        }
        var lower: Double = 0
        var upper: Double = 0
        guard FcRangeGetDouble(range, &lower, &upper) != 0, lower <= upper else {
            return nil
        }
        return lower ... upper
    }

    /// The languages of a value that's a language set, as RFC 3066 tags
    /// such as `en` and `zh-tw`, sorted.
    public func languages(for key: Key = .languages, at position: Int32 = 0) -> [String] {
        var languageSet: OpaquePointer?
        guard FcPatternGetLangSet(internalPointer, key.rawValue, position, &languageSet) == FcResultMatch,
              let languageSet,
              let strings = FcLangSetGetLangs(languageSet) else {
            return []
        }
        defer { FcStrSetDestroy(strings) }
        guard let list = FcStrListCreate(strings) else {
            return []
        }
        defer { FcStrListDone(list) }
        var languages: [String] = []
        while let language = FcStrListNext(list) {
            languages.append(String(cString: language))
        }
        return languages.sorted()
    }

    /// The number of Unicode characters in a value that's a character set.
    public func characterCount(for key: Key = .characters, at position: Int32 = 0) -> Int? {
        var characters: OpaquePointer?
        guard FcPatternGetCharSet(internalPointer, key.rawValue, position, &characters) == FcResultMatch,
              let characters else {
            return nil
        }
        return Int(FcCharSetCount(characters))
    }
}

// MARK: - Equatable

extension Pattern: Equatable {
    
    public static func == (lhs: Pattern, rhs: Pattern) -> Bool {
        FcPatternEqual(lhs.internalPointer, rhs.internalPointer) != 0
    }
}

// MARK: - Hashable

extension Pattern: Hashable {
    
    public func hash(into hasher: inout Hasher) {
        let hashValue = FcPatternHash(internalPointer)
        hasher.combine(hashValue)
    }
}

// MARK: - Accessors

public extension Pattern {
    
    /// Font family
    var family: String? {
        get {
            string(for: .family)
        }
        set {
            if let newValue {
                remove(.family)
                setString(newValue, for: .family)
            } else {
                remove(.family)
            }
        }
    }
    
    /// Font weight
    var weight: FontWeight? {
        get {
            guard let rawValue = integer(for: .weight),
                let weight = FontWeight(rawValue: rawValue) else {
                return nil
            }
            return weight
        }
        set {
            if let newValue {
                remove(.weight)
                setInteger(newValue.rawValue, for: .weight)
            } else {
                remove(.weight)
            }
        }
    }
    
    /// Font slant
    var slant: FontSlant? {
        get {
            guard let rawValue = integer(for: .slant),
                  let slant = FontSlant(rawValue: rawValue) else {
                return nil
            }
            return slant
        }
        set {
            if let newValue {
                remove(.slant)
                setInteger(newValue.rawValue, for: .slant)
            } else {
                remove(.slant)
            }
        }
    }
    
    /// Font width
    var width: FontWidth? {
        get {
            guard let rawValue = integer(for: .width),
                  let width = FontWidth(rawValue: rawValue) else {
                return nil
            }
            return width
        }
        set {
            if let newValue {
                remove(.width)
                setInteger(newValue.rawValue, for: .width)
            } else {
                remove(.width)
            }
        }
    }
}

public extension Pattern {

    /// The style, such as "Bold Italic".
    var style: String? { string(for: .style) }

    /// The full name, such as "DejaVu Sans Bold".
    var fullName: String? { string(for: .fullName) }

    /// The PostScript name, such as "DejaVuSans-Bold".
    var postScriptName: String? { string(for: .postScriptName) }

    /// The font file's path.
    var file: String? { string(for: .file) }

    /// The face's index in its file. A named instance of a variable font
    /// keeps its number in the upper 16 bits.
    var index: Int32? { integer(for: .index) }

    /// The font's format, as FreeType names it: "TrueType", "CFF", "Type 1".
    var fontFormat: String? { string(for: .fontFormat) }

    /// The version in the font's `head` table, as a 16.16 fixed-point number.
    var fontVersion: Int32? { integer(for: .fontVersion) }

    /// Whether the face is a variable font, as a whole rather than one of
    /// its named instances.
    var isVariable: Bool? { bool(for: .variable) }

    /// Whether the face is one named instance of a variable font.
    var isNamedInstance: Bool? { bool(for: .namedInstance) }

    /// Whether the face has outlines, rather than bitmaps only.
    var isOutline: Bool? { bool(for: .outline) }
}

// MARK: - Supporting Types

public extension Pattern {
    
    struct Key: RawRepresentable, Hashable, Sendable {
        
        public let rawValue: String
        
        public init(rawValue: String) {
            self.rawValue = rawValue
        }
        
        private init(_ rawValue: String) {
            self.init(rawValue: rawValue)
        }
    }
}

extension Pattern.Key: ExpressibleByStringLiteral {
    
    public init(stringLiteral value: String) {
        self.init(rawValue: value)
    }
}

extension Pattern.Key: CustomStringConvertible {
    
    public var description: String {
        rawValue
    }
}

public extension Pattern.Key {
    
    static var family: Pattern.Key { .init(FC_FAMILY) }
    
    static var weight: Pattern.Key { .init(FC_WEIGHT) }
    
    static var slant: Pattern.Key { .init(FC_SLANT) }
    
    static var width: Pattern.Key { .init(FC_WIDTH) }

    static var style: Pattern.Key { .init(FC_STYLE) }

    static var fullName: Pattern.Key { .init(FC_FULLNAME) }

    static var postScriptName: Pattern.Key { .init(FC_POSTSCRIPT_NAME) }

    static var foundry: Pattern.Key { .init(FC_FOUNDRY) }

    static var file: Pattern.Key { .init(FC_FILE) }

    static var index: Pattern.Key { .init(FC_INDEX) }

    static var fontFormat: Pattern.Key { .init(FC_FONTFORMAT) }

    static var fontVersion: Pattern.Key { .init(FC_FONTVERSION) }

    static var variable: Pattern.Key { .init(FC_VARIABLE) }

    static var namedInstance: Pattern.Key { .init(FC_NAMED_INSTANCE) }

    static var outline: Pattern.Key { .init(FC_OUTLINE) }

    static var scalable: Pattern.Key { .init(FC_SCALABLE) }

    static var color: Pattern.Key { .init(FC_COLOR) }

    static var spacing: Pattern.Key { .init(FC_SPACING) }

    /// The languages a font covers: a language set.
    static var languages: Pattern.Key { .init(FC_LANG) }

    /// The characters a font covers: a character set.
    static var characters: Pattern.Key { .init(FC_CHARSET) }
}

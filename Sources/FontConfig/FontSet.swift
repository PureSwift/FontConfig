//
//  FontSet.swift
//  FontConfig
//

import CFontConfig

internal extension Pattern {

    /// The patterns of a font set, each with a reference of its own, so
    /// the set can be destroyed after.
    static func patterns(in set: UnsafeMutablePointer<FcFontSet>) -> [Pattern] {
        let count = Int(set.pointee.nfont)
        guard count > 0, let fonts = set.pointee.fonts else {
            return []
        }
        var patterns: [Pattern] = []
        patterns.reserveCapacity(count)
        for index in 0 ..< count {
            guard let font = fonts[index] else { continue }
            FcPatternReference(font)
            patterns.append(Pattern(font))
        }
        return patterns
    }
}

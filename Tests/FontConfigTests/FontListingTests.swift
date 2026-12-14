//
//  FontListingTests.swift
//  FontConfig
//

import Testing
import FontConfig

/// Listing fonts and reading font files, with the fonts the system running
/// the tests has installed.
@Suite struct FontListingTests {

    /// A TrueType font the system has: its file, and its faces as listed.
    static func installedTrueTypeFile() throws -> String {
        let fonts = FontConfiguration.current.fonts(keys: [.file])
        let file = fonts.compactMap(\.file).sorted().first { $0.lowercased().hasSuffix(".ttf") }
        return try #require(file, "No TrueType font is installed")
    }

    @Test func currentConfigurationOutlivesItsValues() {
        for _ in 0 ..< 3 {
            _ = FontConfiguration.current.fonts(keys: [.family])
        }
        #expect(!FontConfiguration.current.fonts(keys: [.family]).isEmpty)
    }

    @Test func listsInstalledFonts() throws {
        let fonts = FontConfiguration.current.fonts(keys: [.family, .style, .file, .index])
        try #require(!fonts.isEmpty, "No fonts are installed")
        for font in fonts {
            #expect(font.family != nil)
            #expect(font.file != nil)
            #expect(font.index != nil)
            // Only the keys asked for.
            #expect(font.postScriptName == nil)
        }
    }

    @Test func listsFontsMatchingAPattern() throws {
        let configuration = FontConfiguration.current
        let family = try #require(configuration.fonts(keys: [.family]).compactMap(\.family).sorted().first)
        let pattern = Pattern()
        pattern.family = family
        let fonts = configuration.fonts(matching: pattern, keys: [.family, .file])
        #expect(!fonts.isEmpty)
        for font in fonts {
            #expect(font.strings(for: .family).contains(family))
        }
    }

    @Test func readsTheFacesInAFile() throws {
        let file = try Self.installedTrueTypeFile()
        let faces = FontConfiguration.faces(inFile: file)
        let face = try #require(faces.first)
        #expect(face.file == file)
        #expect(face.index == 0)
        #expect(face.family != nil)
        #expect(face.strings(for: .family).first == face.family)
        #expect(face.style != nil)
        #expect(face.postScriptName != nil)
        #expect(face.fontFormat == "TrueType")
        #expect(face.isOutline == true)
        #expect(face.double(for: .weight) != nil)
        #expect(!face.languages().isEmpty)
        #expect((face.characterCount() ?? 0) > 0)
    }

    @Test func readsNothingFromAFileThatIsNotAFont() {
        #expect(FontConfiguration.faces(inFile: #filePath).isEmpty)
        #expect(FontConfiguration.faces(inFile: "/nonexistent/font.ttf").isEmpty)
    }

    @Test func addsFontsForTheApplication() throws {
        let file = try Self.installedTrueTypeFile()
        let configuration = FontConfiguration()
        #expect(configuration.fonts(keys: [.file]).isEmpty)

        #expect(configuration.addApplicationFont(file: file))
        let fonts = configuration.fonts(keys: [.family, .file, .index])
        #expect(!fonts.isEmpty)
        #expect(fonts.allSatisfy { $0.file == file })
        let families = Set(fonts.compactMap(\.family))
        #expect(families == Set(FontConfiguration.faces(inFile: file).compactMap(\.family)))

        configuration.removeApplicationFonts()
        #expect(configuration.fonts(keys: [.file]).isEmpty)
        #expect(!configuration.addApplicationFont(file: "/nonexistent/font.ttf"))
    }

    @Test func staysUpToDate() {
        #expect(FontConfiguration.bringUpToDate())
        #expect(FontConfiguration.current.isUpToDate)
    }

    @Test func reloadsFonts() {
        let count = FontConfiguration.current.fonts(keys: [.file, .index]).count
        #expect(FontConfiguration.reload())
        #expect(FontConfiguration.current.fonts(keys: [.file, .index]).count == count)
    }
}

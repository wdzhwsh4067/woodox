import AppKit

/// Finds an app by the name people say, in English or Chinese: "Notes" and "备忘录" are the same app.
public enum Apps {
    static let folders = ["/Applications", "/Applications/Utilities", "/System/Applications", "/System/Applications/Utilities",
                          NSHomeDirectory() + "/Applications"]
    /// Apps that live outside those folders.
    static let extra = ["/System/Library/CoreServices/Finder.app", "/Applications/Safari.app"]

    public static func find(_ name: String) -> URL? {
        var want = Grounder.normalize(name)
        for ending in ["app", "软件", "应用"] where want.count > ending.count && want.hasSuffix(ending) {
            want.removeLast(ending.count)
        }
        guard !want.isEmpty else { return nil }
        var partial: [URL] = []
        for url in all() {
            let known = names(url).map(Grounder.normalize)
            if known.contains(want) { return url }
            if known.contains(where: { $0.contains(want) }) { partial.append(url) }
        }
        return partial.count == 1 ? partial[0] : nil
    }

    static func all() -> [URL] {
        let files = FileManager.default
        let listed = folders.flatMap { folder in
            ((try? files.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".app") }.map { folder + "/" + $0 }
        }
        return (listed + extra.filter { files.fileExists(atPath: $0) }).map { URL(fileURLWithPath: $0) }
    }

    static func names(_ app: URL) -> Set<String> {
        var out: Set = [app.deletingPathExtension().lastPathComponent, FileManager.default.displayName(atPath: app.path)]
        func add(_ d: NSDictionary?) {
            for key in ["CFBundleDisplayName", "CFBundleName"] { if let n = d?[key] as? String { out.insert(n) } }
        }
        let resources = app.appendingPathComponent("Contents/Resources")
        let table = NSDictionary(contentsOf: resources.appendingPathComponent("InfoPlist.loctable"))
        for language in ["zh_CN", "zh-Hans"] {
            add(table?[language] as? NSDictionary)
            add(NSDictionary(contentsOf: resources.appendingPathComponent("\(language).lproj/InfoPlist.strings")))
        }
        return out.filter { !$0.isEmpty }
    }
}

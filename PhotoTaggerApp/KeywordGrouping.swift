import Foundation

// MARK: - Keyword grouping ----------------------------------------------------

/// Text before the first " - ", e.g. "Sports" for "Sports - Football".
func groupPrefix(_ k: String) -> String? {
    guard let r = k.range(of: " - ") else { return nil }
    let p = String(k[..<r.lowerBound])
    return p.isEmpty ? nil : p
}

struct KeywordSection: Identifiable {
    let title: String
    let keywords: [String]
    var id: String { title }
}

func buildSections(_ keywords: [String]) -> [KeywordSection] {
    var prefixCounts: [String: Int] = [:]
    for k in keywords { if let p = groupPrefix(k) { prefixCounts[p, default: 0] += 1 } }
    let groups = Set(prefixCounts.filter { $0.value >= 2 }.map(\.key))

    var bySection: [String: [String]] = [:]
    for k in keywords {
        let section: String
        if let p = groupPrefix(k), groups.contains(p) { section = p }
        else if groups.contains(k) { section = k }
        else { section = "Other" }
        bySection[section, default: []].append(k)
    }

    let titles = bySection.keys.sorted { a, b in
        let ia = pinnedSections.firstIndex(of: a) ?? Int.max
        let ib = pinnedSections.firstIndex(of: b) ?? Int.max
        if ia != ib { return ia < ib }
        return a.localizedCaseInsensitiveCompare(b) == .orderedAscending
    }
    return titles.map { t in
        let list = bySection[t]!.sorted { a, b in
            if a == t { return true }
            if b == t { return false }
            return a.localizedCaseInsensitiveCompare(b) == .orderedAscending
        }
        return KeywordSection(title: t, keywords: list)
    }
}

/// Button text: drop the section prefix so more of the name fits.
func displayLabel(_ k: String, section: String) -> String {
    if section == "Other" || section == "Recent" { return k }
    if k == section { return "\(section) (general)" }
    let pre = section + " - "
    return k.hasPrefix(pre) ? String(k.dropFirst(pre.count)) : k
}
import Foundation

/// Finding inside the editor: the places as UTF-16 ranges (what the text view counts in) and which of them comes next. Without UIKit: tests/editorcore.
struct EditorFind {
    private(set) var hits: [NSRange] = []
    private(set) var more = false                  // there are more than `limit`
    static let limit = 5000

    init() {}
    init(_ text: String, _ query: String, sensitive: Bool, limit: Int = EditorFind.limit, cancelled: () -> Bool = { false }) {
        let got = DocumentTools.search(text, query, sensitive: sensitive, regex: false, limit: limit, cancelled: cancelled)
        more = got.truncated || got.timedOut
        // One walk through the text: the places come in order and do not overlap.
        var at = text.startIndex, units = 0
        for h in got.hits {
            units += text.utf16.distance(from: at, to: h.range.lowerBound)
            let n = text.utf16.distance(from: h.range.lowerBound, to: h.range.upperBound)
            hits.append(NSRange(location: units, length: n))
            units += n; at = h.range.upperBound
        }
    }

    /// While the words are typed: the first place at or behind the caret, else the first of the text.
    func first(from caret: Int) -> Int? { hits.isEmpty ? nil : after(caret) ?? 0 }
    /// Next or previous place seen from what is selected; round at the ends.
    func step(from selection: NSRange, forward: Bool) -> Int? {
        guard !hits.isEmpty else { return nil }
        if forward {
            let i = after(selection.location) ?? 0
            return hits[i] == selection ? (i + 1) % hits.count : i
        }
        return ((after(selection.location) ?? hits.count) - 1 + hits.count) % hits.count
    }
    /// Place in the list of what is selected.
    func index(of selection: NSRange) -> Int? { after(selection.location).flatMap { hits[$0] == selection ? $0 : nil } }
    /// First place that does not begin before `p`.
    private func after(_ p: Int) -> Int? {
        var lo = 0, hi = hits.count
        while lo < hi { let m = (lo + hi) / 2; if hits[m].location < p { lo = m + 1 } else { hi = m } }
        return lo < hits.count ? lo : nil
    }
}

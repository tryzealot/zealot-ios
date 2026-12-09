import Foundation

/// One item per non-empty structured changelog message. Releases uploaded
/// without structured entries fall back to their text changelog, split into
/// lines with a leading bullet marker removed.
public func changelogItems(for release: Release) -> [String] {
    let messages = release.changelog
        .map { $0.message.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }

    if !messages.isEmpty { return messages }
    return textChangelogItems(release.textChangelog)
}

/// Flattens the changelogs of several Releases into one list.
public func changelogItems(for releases: [Release]) -> [String] {
    releases.flatMap { changelogItems(for: $0) }
}

private func textChangelogItems(_ text: String?) -> [String] {
    guard let text = text else { return [] }

    return text
        .split(whereSeparator: { $0.isNewline })
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .map { line in
            for prefix in ["- ", "* ", "• "] where line.hasPrefix(prefix) {
                return String(line.dropFirst(prefix.count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return line
        }
        .filter { !$0.isEmpty }
}

import Foundation

/// One word for each day of the year, from a list that comes with the saver.
struct WordOfTheDay {
    let word: String
    let say: String                 // how it is said, syllable by syllable, the stressed one in capitals
    let part: String                // noun, verb, adjective…
    let meaning: String
    let example: String             // a sentence with Quack in it

    static var today: WordOfTheDay { on(Env.now.date) }

    static func on(_ date: Date) -> WordOfTheDay {
        let c = Almanack.calendar.dateComponents([.month, .day], from: date)
        let key = String(format: "%02d-%02d", c.month ?? 1, c.day ?? 1)
        return table[key] ?? WordOfTheDay(word: "duckling", say: "DUK-ling", part: "noun", meaning: "A young duck.", example: "Quack insists he is no longer a duckling.")
    }

    /// Month and day to word. The list is one line for each day: `MM-DD|word|say|part|meaning|example`.
    static let table: [String: WordOfTheDay] = {
        var t: [String: WordOfTheDay] = [:]
        for line in wordList.split(separator: "\n") {
            let f = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard f.count == 6 else { continue }
            t[f[0]] = WordOfTheDay(word: f[1], say: f[2], part: f[3], meaning: f[4], example: f[5])
        }
        return t
    }()
}

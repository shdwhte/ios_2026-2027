import Foundation

protocol PriorityDetecting {
    func detect(in text: String) -> (priority: Priority, range: Range<String.Index>?)
}

struct PriorityDetector: PriorityDetecting {
    // Заперечні фрази ("не терміново", "не важливо") містять слова з `high`,
    // тому `low` перевіряється 1.
    private let low = ["не терміново", "не важливо", "не горить", "пізніше", "колись"]
    private let high = ["терміново", "негайно", "критично", "важливо", "горить", "urgent", "asap"]

    func detect(in text: String) -> (priority: Priority, range: Range<String.Index>?) {
        for word in low {
            if let r = text.range(of: word, options: .caseInsensitive) { return (.low, r) }
        }
        for word in high {
            if let r = text.range(of: word, options: .caseInsensitive) { return (.high, r) }
        }
        return (.medium, nil)
    }
}
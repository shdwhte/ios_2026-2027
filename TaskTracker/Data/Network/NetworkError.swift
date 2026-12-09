import Foundation

/// Три різні типи відмов мережевого шару (вимога лаби 4, п. 6).
enum NetworkError: Error, Equatable {
    /// Запит не дійшов до сервера або відповідь не прийшла (немає інтернету, тайм-аут, DNS).
    case transport(URLError.Code)
    /// Сервер відповів, але статус не 2xx (404, 500 тощо).
    case httpStatus(Int)
    /// Статус був успішним, але JSON не збігається з очікуваною моделлю.
    case decoding

    /// Зрозуміле повідомлення для користувача.
    var userMessage: String {
        switch self {
        case .transport(let code):
            switch code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "Немає підключення до інтернету. Перевірте мережу й спробуйте ще раз."
            case .timedOut:
                return "Сервер занадто довго відповідає. Спробуйте ще раз."
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                return "Не вдалося знайти сервер. Перевірте з'єднання й спробуйте ще раз."
            default:
                return "Не вдалося зв'язатися із сервером. Спробуйте ще раз."
            }
        case .httpStatus(let code):
            if code == 404 {
                return "Потрібні дані не знайдено на сервері (помилка 404)."
            }
            if (500...599).contains(code) {
                return "Сервер тимчасово недоступний (помилка \(code)). Спробуйте пізніше."
            }
            return "Сервер повернув помилку (код \(code))."
        case .decoding:
            return "Сервер надіслав дані в неочікуваному форматі."
        }
    }
}
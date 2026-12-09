import Foundation
import ZealotPresentation

enum FixtureLoader {
    static func data(_ name: String) throws -> Data {
        let bundle = Bundle.module
        if let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures") {
            return try Data(contentsOf: url)
        }
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw FixtureError.missing(name)
        }
        return try Data(contentsOf: url)
    }

    static func channel(_ name: String) throws -> Channel {
        try JSONDecoder().decode(Channel.self, from: try data(name))
    }
}

enum FixtureError: Error {
    case missing(String)
}

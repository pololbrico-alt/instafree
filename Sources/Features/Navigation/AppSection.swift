import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case home
    case search
    case create
    case messages
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Accueil"
        case .search: return "Recherche"
        case .create: return "Publier"
        case .messages: return "Messages"
        case .profile: return "Profil"
        }
    }

    func symbolName(isSelected: Bool) -> String {
        switch self {
        case .home:
            return isSelected ? "house.fill" : "house"
        case .search:
            return "magnifyingglass"
        case .create:
            return isSelected ? "plus.square.fill" : "plus.square"
        case .messages:
            return isSelected ? "paperplane.fill" : "paperplane"
        case .profile:
            return isSelected ? "person.crop.circle.fill" : "person.crop.circle"
        }
    }

    var accessibilityIdentifier: String {
        "tab.\(rawValue)"
    }
}

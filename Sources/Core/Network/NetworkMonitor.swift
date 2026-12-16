import Foundation
import Network
import Observation

/// Real-time network reachability monitor backed by `NWPathMonitor`.
@Observable
@MainActor
final class NetworkMonitor {
    private(set) var isConnected: Bool = true
    private(set) var interfaceDescription: String = "En ligne"

    private let monitor: NWPathMonitor
    private let queue = DispatchQueue(label: "org.instafree.app.network", qos: .utility)

    init(startMonitoring: Bool = true) {
        self.monitor = NWPathMonitor()
        if startMonitoring {
            start()
        }
    }

    func start() {
        monitor.pathUpdateHandler = { [weak self] path in
            let connected = path.status == .satisfied
            let description: String
            if !connected {
                description = "Hors connexion"
            } else if path.usesInterfaceType(.wifi) {
                description = "Wi-Fi"
            } else if path.usesInterfaceType(.cellular) {
                description = "Cellulaire"
            } else {
                description = "Connecté"
            }
            Task { @MainActor [weak self] in
                self?.isConnected = connected
                self?.interfaceDescription = description
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}

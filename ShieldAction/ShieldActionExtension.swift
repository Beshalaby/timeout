import ManagedSettings

class ShieldActionExtension: ShieldActionDelegate {
    // Note: No 'override' because it's a protocol requirement
    func handle(action: ShieldAction, for application: Application) async -> ShieldActionResponse {
        switch action {
        case .primaryButtonPressed:
            return .close
        case .secondaryButtonPressed:
            return .defer
        @unknown default:
            return .close
        }
    }
    
    func handle(action: ShieldAction, for webDomain: WebDomain) async -> ShieldActionResponse {
        switch action {
        case .primaryButtonPressed:
            return .close
        case .secondaryButtonPressed:
            return .defer
        @unknown default:
            return .close
        }
    }
    
    func handle(action: ShieldAction, for category: ActivityCategory) async -> ShieldActionResponse {
        switch action {
        case .primaryButtonPressed:
            return .close
        case .secondaryButtonPressed:
            return .defer
        @unknown default:
            return .close
        }
    }
}


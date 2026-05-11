import Foundation
import SwiftUI
import Combine

/// Owns the navigation stack's path. Bound to `NavigationStack(path:)` inside
/// `RouteHost`, so mutating `path` (or calling `push` / `pop` / `popToRoot` /
/// `replace`) directly updates what's on screen.
///
/// `@MainActor` because every method touches `@Published` UI state.
/// `ObservableObject` (not `@Observable`) for iOS 16 compatibility.
///
/// **Where it lives:** a single instance is created in `OasisApp` and
/// injected via `.environmentObject(router)`, so any descendant view can
/// grab it with `@EnvironmentObject var router: Router` and push routes
/// without threading parameters down the view tree.
@MainActor
final class Router: ObservableObject {

    /// Source of truth for the navigation stack. `[Route]` (rather than
    /// `NavigationPath`) so callers can `switch` over it exhaustively in
    /// tests and debugging.
    @Published var path: [Route] = []

    /// Push a new screen onto the stack.
    func push(_ route: Route) {
        path.append(route)
    }

    /// Pop the top screen. No-op when the stack is already at root.
    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Pop everything and return to the root.
    func popToRoot() {
        path.removeAll()
    }

    /// Replace the entire stack atomically. Use for deep-link entry —
    /// e.g. `router.replace(with: [.hotels(place)])` opens the hotels
    /// screen as if the user had searched and tapped from the root.
    func replace(with routes: [Route]) {
        path = routes
    }
}

import ScopeConnect
import ScopeUI

@MainActor
enum Launch {
  static func begin(model: InstrumentModel, focus: String?) {
    model.focus(session: focus)
    model.start()
  }

  static func opensWindow(_ arguments: [String] = CommandLine.arguments) -> Bool {
    if arguments.contains(windowFlag) { return true }
    return !arguments.contains { $0.hasPrefix(diagnosticPrefix) }
  }

  // Deliberate: a settings file an older ctxscope connected still starts the app with every
  // session, and only a person starts ctxscope, so that launch ends before it shows anything.
  nonisolated static func isFromRetiredHook(_ arguments: [String] = CommandLine.arguments) -> Bool {
    arguments.contains(HookWiring.retiredWokenFlag) && !arguments.contains(windowFlag)
  }

  nonisolated static let windowFlag = "--window"
  nonisolated static let diagnosticPrefix = "--print-"
}

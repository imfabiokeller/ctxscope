import Foundation
import Testing

@testable import ScopeConnect

@Suite("the entry an older ctxscope used to start itself")
struct RetiredWakeTests {
  static let port: UInt16 = 45871
  static let oldCommand = "open -g ctxscope://wake --args --woken || true"

  private static func wakeGroup(_ command: String = oldCommand) -> String {
    "{\"matcher\": \"startup|resume|clear|fork\", \"hooks\": "
      + "[{\"type\": \"command\", \"command\": \"\(command)\", \"async\": true, \"timeout\": 5}]}"
  }

  private static func endGroup() -> String {
    "{\"hooks\": [{\"type\": \"http\", \"url\": \"\(HookWiring.url(port: port))\", \"timeout\": 1}]}"
  }

  @Test("connect writes nothing that runs when a session starts")
  func nothingOnSessionStart() throws {
    let on = try SettingsEdit.connected(nil, port: Self.port)
    #expect(try JSONSpan.parse(on)["hooks"]?.members?.map(\.name) == ["SessionEnd"])
    #expect(try SettingsEdit.installedEvents(on) == ["SessionEnd"])
    #expect(!String(decoding: on, as: UTF8.self).contains(HookWiring.retiredWake))
  }

  @Test("connect takes the old start entry out, in either form it was written")
  func connectRetiresIt() throws {
    for command in [Self.oldCommand, "open -g ctxscope://wake || true"] {
      var text = "{\n  \"hooks\": {\n    \"SessionEnd\": [\(Self.endGroup())],\n"
      text += "    \"SessionStart\": [\(Self.wakeGroup(command))]\n  }\n}\n"
      let old = Data(text.utf8)
      #expect(try SettingsEdit.installedEvents(old) == ["SessionEnd", "SessionStart"])

      let now = try SettingsEdit.connected(old, port: Self.port)
      #expect(try SettingsEdit.installedEvents(now) == ["SessionEnd"])
      #expect(try JSONSpan.parse(now)["hooks"]?["SessionStart"] == nil)
      #expect(!String(decoding: now, as: UTF8.self).contains(HookWiring.retiredWake))
    }
  }

  @Test("disconnect takes it out too")
  func disconnectRemovesIt() throws {
    let text = "{\n  \"hooks\": {\n    \"SessionStart\": [\(Self.wakeGroup())]\n  }\n}\n"
    #expect(try SettingsEdit.installedEvents(Data(text.utf8)) == ["SessionStart"])
    let off = try SettingsEdit.disconnected(Data(text.utf8))
    #expect(try SettingsEdit.installedEvents(off).isEmpty)
    #expect(!String(decoding: off, as: UTF8.self).contains(HookWiring.retiredWake))
  }

  @Test("an older ctxscope's seven entries become one")
  func sevenBecomeOne() throws {
    let original = Data("{\n  \"model\": \"opus\"\n}\n".utf8)
    let retired = ["UserPromptSubmit", "Stop", "SubagentStart", "SubagentStop", "PostModelSwitch"]
    var text = "{\n  \"model\": \"opus\",\n  \"hooks\": {\n"
    for event in retired + ["SessionEnd"] {
      text += "    \"\(event)\": [\(Self.endGroup())],\n"
    }
    text += "    \"SessionStart\": [\(Self.wakeGroup())]\n  }\n}\n"
    let old = Data(text.utf8)
    #expect(try SettingsEdit.installedEvents(old).count == 7)

    let now = try SettingsEdit.connected(old, port: Self.port)
    #expect(try SettingsEdit.installedEvents(now) == Set(HookWiring.events))
    #expect(try SettingsEdit.installedPorts(now) == [Self.port])
    let written = String(decoding: now, as: UTF8.self)
    for gone in retired + ["SessionStart"] {
      #expect(!written.contains(gone), "\(gone) is still in the file")
    }
    #expect(written.contains("\"model\": \"opus\""))

    #expect(try SettingsEdit.disconnected(now, original: original) == original)
  }

  @Test("somebody else's command hook on session start is theirs")
  func foreignCommandHook() throws {
    let theirs = "{\"hooks\": [{\"type\": \"command\", \"command\": \"say hello\"}]}"
    let original = Data("{\n  \"hooks\": {\n    \"SessionStart\": [\(theirs)]\n  }\n}\n".utf8)
    #expect(try SettingsEdit.installedEvents(original).isEmpty)
    let on = try SettingsEdit.connected(original, port: Self.port)
    #expect(try JSONSpan.parse(on)["hooks"]?["SessionStart"]?.elements?.count == 1)
    #expect(try SettingsEdit.disconnected(on, original: original) == original)

    var text = "{\n  \"hooks\": {\n    \"SessionStart\": [\(theirs), \(Self.wakeGroup())]\n"
    text += "  }\n}\n"
    let shared = try SettingsEdit.connected(Data(text.utf8), port: Self.port)
    #expect(try JSONSpan.parse(shared)["hooks"]?["SessionStart"]?.elements?.count == 1)
    #expect(String(decoding: shared, as: UTF8.self).contains("say hello"))
    #expect(!String(decoding: shared, as: UTF8.self).contains(HookWiring.retiredWake))
  }

  @Test("status reports it as an entry from an older ctxscope")
  func retired() throws {
    var text = "{\n  \"hooks\": {\n    \"SessionEnd\": [\(Self.endGroup())],\n"
    text += "    \"SessionStart\": [\(Self.wakeGroup())]\n  }\n}\n"
    let home = ClaudeHome(root: URL(fileURLWithPath: "/tmp/ctxscope-tests"))
    let files = MemoryFiles([home.settings.path: Data(text.utf8)])
    let connect = ConnectService(home: home, files: files)
    let status = try connect.status()
    #expect(status.isConnected)
    #expect(status.retired == ["SessionStart"])
    #expect(status.needsReconnect(listening: Self.port))

    try connect.apply(try connect.plan(.connect(port: Self.port)))
    #expect(try connect.status().retired.isEmpty)
    #expect(try connect.status().needsReconnect(listening: Self.port) == false)
  }
}

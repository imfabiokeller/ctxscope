import Foundation
import ScopeConnect
import ScopeCore
import ScopeUI
import Testing

@testable import ctxscope

@Suite("what a launch does")
@MainActor
struct LaunchTests {
  private func model() -> (InstrumentModel, String) {
    let recording = SyntheticRecording.make()
    return (InstrumentModel(feed: RecordingFeed(recordings: [recording])), recording.sessionID)
  }

  @Test("a launch opens the focused session")
  func opensIt() async throws {
    let (model, session) = model()
    Launch.begin(model: model, focus: session)
    await model.settle()
    #expect(model.recording?.sessionID == session)
    model.stop()
  }

  @Test("a launch by hand opens the window, and nothing else does")
  func opensTheWindow() {
    #expect(Launch.opensWindow(["/x/ctxscope"]))
    #expect(!Launch.opensWindow(["/x/ctxscope", "--print-status"]))
    #expect(!Launch.opensWindow(["/x/ctxscope", "--print-hooks", "/tmp/x"]))
    #expect(!Launch.opensWindow(["/x/ctxscope", "--print-appearance"]))
  }

  @Test("a launch by an older ctxscope's session start entry ends at once")
  func retiredHookLaunch() {
    #expect(Launch.isFromRetiredHook(["/x/ctxscope", HookWiring.retiredWokenFlag]))
    #expect(!Launch.isFromRetiredHook(["/x/ctxscope"]))
    #expect(!Launch.isFromRetiredHook(["/x/ctxscope", Launch.windowFlag]))
    #expect(
      !Launch.isFromRetiredHook(["/x/ctxscope", HookWiring.retiredWokenFlag, Launch.windowFlag]))
  }
}

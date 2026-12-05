import Testing

@testable import ctxscope

@Suite("the power control")
@MainActor
struct PowerTests {
  @Test("every launch starts on, because only a person starts ctxscope")
  func startsOn() {
    #expect(!Power().isOff)
  }

  @Test("turning it off and on again tells whoever is listening, once")
  func transitions() {
    let power = Power()
    var stopped = 0
    var started = 0
    power.onOff = { stopped += 1 }
    power.onOn = { started += 1 }
    power.on()
    #expect(started == 0, "it was already on")
    power.off()
    power.off()
    #expect(stopped == 1)
    #expect(power.isOff)
    power.on()
    power.on()
    #expect(started == 1)
    #expect(!power.isOff)
  }
}

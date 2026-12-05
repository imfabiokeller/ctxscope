@MainActor
final class Power {
  private(set) var isOff = false
  var onOff: (() -> Void)?
  var onOn: (() -> Void)?

  func off() {
    guard !isOff else { return }
    isOff = true
    onOff?()
  }

  func on() {
    guard isOff else { return }
    isOff = false
    onOn?()
  }
}

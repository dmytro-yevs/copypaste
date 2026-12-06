import ApplicationServices
import Cocoa

struct QuickPasteDisplay {
  let frame: NSRect
  let visibleFrame: NSRect
}

func quickPasteInspectorFrame(current: NSRect, visible: NSRect, expanded: Bool) -> NSRect {
  let width = min(expanded ? 816 : 448, visible.width)
  let height = min(current.height, visible.height)
  let x = min(max(current.minX, visible.minX), max(visible.minX, visible.maxX - width))
  let y = min(max(current.maxY - height, visible.minY), max(visible.minY, visible.maxY - height))
  return NSRect(x: x, y: y, width: width, height: height)
}

func quickPasteTrayFrame(
  anchor: NSRect,
  size: NSSize,
  displays: [QuickPasteDisplay],
  gap: CGFloat = 8
) -> NSRect {
  let center = NSPoint(x: anchor.midX, y: anchor.midY)
  guard let display = displays.first(where: { $0.frame.contains(center) }) ?? displays.first else {
    return NSRect(origin: anchor.origin, size: NSSize(width: size.width, height: min(size.height, 600)))
  }
  let visible = display.visibleFrame
  let below = max(0, min(anchor.minY - gap, visible.maxY) - visible.minY)
  let above = max(0, visible.maxY - max(anchor.maxY + gap, visible.minY))
  let opensBelow = below >= above
  let width = min(size.width, visible.width)
  let height = min(size.height, 600, opensBelow ? below : above)
  let x = min(max(anchor.maxX - width, visible.minX), visible.maxX - width)
  let y = opensBelow
    ? min(anchor.minY - gap, visible.maxY) - height
    : max(anchor.maxY + gap, visible.minY)
  return NSRect(x: x, y: y, width: width, height: height)
}

func quickPasteFrame(
  cursor: NSPoint,
  size: NSSize,
  displays: [QuickPasteDisplay],
  gap: CGFloat = 8
) -> NSRect {
  guard let display = displays.first(where: { $0.frame.contains(cursor) }) ?? displays.first else {
    return NSRect(origin: cursor, size: size)
  }
  let visible = display.visibleFrame
  let width = min(size.width, visible.width)
  let height = min(size.height, visible.height)
  let maximumX = max(visible.minX, visible.maxX - width)
  let x = min(max(cursor.x, visible.minX), maximumX)
  let requestedTop = cursor.y - gap
  let maximumY = max(visible.minY, visible.maxY - height)
  let y = min(max(requestedTop - height, visible.minY), maximumY)
  return NSRect(x: x, y: y, width: width, height: height)
}

enum QuickPastePlacement {
  case caret, pointer, center

  init(argument: Any?) {
    switch argument as? String {
    case "pointer": self = .pointer
    case "center": self = .center
    default: self = .caret
    }
  }
}

/// Opens below the caret line, or above it when there is more room there,
/// shortened to the room it gets but not below `minimumHeight`. Nil when the
/// caret is on no display.
func quickPasteCaretFrame(
  caret: NSRect,
  size: NSSize,
  displays: [QuickPasteDisplay],
  gap: CGFloat = 8,
  minimumHeight: CGFloat = 320
) -> NSRect? {
  let center = NSPoint(x: caret.midX, y: caret.midY)
  guard let display = displays.first(where: { $0.frame.contains(center) }) else { return nil }
  let visible = display.visibleFrame
  let width = min(size.width, visible.width)
  let wanted = min(size.height, visible.height)
  let below = max(0, caret.minY - gap - visible.minY)
  let above = max(0, visible.maxY - caret.maxY - gap)
  let opensBelow = below >= wanted || below >= above
  let room = opensBelow ? below : above
  let height = min(wanted, max(room, min(minimumHeight, wanted)))
  let x = min(max(caret.minX, visible.minX), max(visible.minX, visible.maxX - width))
  let requested = opensBelow ? caret.minY - gap - height : caret.maxY + gap
  let y = min(max(requested, visible.minY), max(visible.minY, visible.maxY - height))
  return NSRect(x: x, y: y, width: width, height: height)
}

func quickPasteCenterFrame(point: NSPoint, size: NSSize, displays: [QuickPasteDisplay]) -> NSRect {
  guard let display = displays.first(where: { $0.frame.contains(point) }) ?? displays.first else {
    return NSRect(origin: point, size: size)
  }
  let visible = display.visibleFrame
  let width = min(size.width, visible.width)
  let height = min(size.height, visible.height)
  return NSRect(
    x: (visible.midX - width / 2).rounded(), y: (visible.midY - height / 2).rounded(),
    width: width, height: height
  )
}

/// Without a caret, `.caret` opens at the pointer as `.pointer` does.
func quickPastePlacedFrame(
  placement: QuickPastePlacement,
  caret: NSRect?,
  cursor: NSPoint,
  size: NSSize,
  displays: [QuickPasteDisplay]
) -> NSRect {
  switch placement {
  case .caret:
    if let caret, let frame = quickPasteCaretFrame(caret: caret, size: size, displays: displays) {
      return frame
    }
    return quickPasteFrame(cursor: cursor, size: size, displays: displays)
  case .pointer:
    return quickPasteFrame(cursor: cursor, size: size, displays: displays)
  case .center:
    return quickPasteCenterFrame(point: cursor, size: size, displays: displays)
  }
}

/// The text caret of an application's focused element, or a small focused
/// element itself, in Cocoa screen coordinates. Needs Accessibility access.
enum MacosFocusedCaret {
  // Larger elements, such as a whole web page, say nothing about the caret.
  static let maximumElementHeight: CGFloat = 120
  // A busy application must not hold up the shortcut.
  static let timeout: Float = 0.15

  static func bounds(pid: pid_t) -> NSRect? {
    guard pid > 0, MacosAccessibility.isTrusted(prompt: false),
          let primary = NSScreen.screens.first else { return nil }
    let application = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(application, timeout)
    guard let focused = attribute(application, kAXFocusedUIElementAttribute),
          CFGetTypeID(focused) == AXUIElementGetTypeID() else { return nil }
    let element = focused as! AXUIElement
    AXUIElementSetMessagingTimeout(element, timeout)
    guard let rect = caret(element) ?? frame(element),
          rect.minX.isFinite, rect.minY.isFinite, rect.height.isFinite, rect.height > 0 else {
      return nil
    }
    // Accessibility measures from the top-left of the primary display.
    return NSRect(
      x: rect.minX, y: primary.frame.maxY - rect.maxY,
      width: max(rect.width, 1), height: rect.height
    )
  }

  private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else {
      return nil
    }
    return value
  }

  private static func rect(_ value: CFTypeRef?) -> CGRect? {
    guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
    var rect = CGRect.zero
    guard AXValueGetValue(value as! AXValue, .cgRect, &rect) else { return nil }
    return rect
  }

  private static func caret(_ element: AXUIElement) -> CGRect? {
    guard let range = attribute(element, kAXSelectedTextRangeAttribute),
          CFGetTypeID(range) == AXValueGetTypeID() else { return nil }
    var bounds: CFTypeRef?
    guard AXUIElementCopyParameterizedAttributeValue(
      element, kAXBoundsForRangeParameterizedAttribute as CFString, range, &bounds
    ) == .success, let caret = rect(bounds), caret.origin != .zero else { return nil }
    return caret
  }

  private static func frame(_ element: AXUIElement) -> CGRect? {
    guard let position = attribute(element, kAXPositionAttribute),
          CFGetTypeID(position) == AXValueGetTypeID(),
          let size = attribute(element, kAXSizeAttribute),
          CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
    var origin = CGPoint.zero
    var extent = CGSize.zero
    guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
          AXValueGetValue(size as! AXValue, .cgSize, &extent),
          extent.height <= maximumElementHeight else { return nil }
    return CGRect(origin: origin, size: extent)
  }
}

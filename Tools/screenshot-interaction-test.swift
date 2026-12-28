import AppKit

@main
@MainActor
struct ScreenshotInteractionTests {
    static var failures = 0

    static func check(_ condition: @autoclosure () -> Bool, _ message: String) {
        if condition() { print("PASS  \(message)") }
        else { failures += 1; print("FAIL  \(message)") }
    }

    static func main() {
        _ = NSApplication.shared
        let previousApp = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let previousKey = NSApp.keyWindow
        let cursor = NSCursor.current
        defer { cursor.set() }
        let frame = CGRect(x: -10_000, y: -10_000, width: 100, height: 100)
        let view = ScreenshotSelectionView(screenFrame: frame, visibleFrame: frame, roundedCorners: true)
        let panel = ScreenshotSelectionPanel(screenFrame: frame, contentView: view)
        defer { panel.deactivate() }
        check(panel.styleMask.contains(.nonactivatingPanel), "overlay does not activate Spotter")
        check(!panel.canBecomeKey && !panel.canBecomeMain, "overlay cannot steal menu keyboard focus")
        check(panel.becomesKeyOnlyIfNeeded && !view.needsPanelToBecomeKey, "selection clicks never request key focus")
        check(!view.acceptsFirstResponder, "selection view does not claim keyboard input")
        check(panel.ignoresMouseEvents, "overlay leaves system window focus untouched; the temporary pointer tap owns selection")
        panel.activate()
        check(!panel.isKeyWindow && NSApp.keyWindow === previousKey, "presenting overlay preserves the previous key window")
        check(NSWorkspace.shared.frontmostApplication?.processIdentifier == previousApp, "presentation preserves the frontmost app")
        check(ScreenshotSelectionKey.allCases.map(\.rawValue) == [53, 49, 48], "transient capture keys cover Escape Space and Tab")
        check(Set(ScreenshotSelectionKey.allCases.map(\.id)).count == 3, "each transient key has its own release identity")

        let target = CGRect(x: 12, y: 16, width: 60, height: 40)
        view.setElementHighlight(target)
        view.layoutSubtreeIfNeeded()
        let border = view.layer?.sublayers?.first { $0.borderWidth > 0 }
        check(border?.frame == target && border?.isHidden == false, "border matches the selected area")
        check(border?.borderColor == NSColor.systemBlue.cgColor, "selection uses system blue")
        let pulse = border?.animation(forKey: "pulse") as? CABasicAnimation
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            check(pulse == nil, "Reduce Motion keeps a steady border")
        } else {
            check(pulse?.keyPath == "borderWidth" && pulse?.autoreverses == true && pulse?.repeatCount == .infinity,
                "the hover highlight continuously pulses in width")
        }
        let moved = target.offsetBy(dx: 4, dy: 8)
        view.setElementHighlight(moved)
        view.layoutSubtreeIfNeeded()
        check(border?.frame == moved && border?.animation(forKey: "pulse") === pulse,
            "moving the highlight preserves the pulse")
        check(border?.animation(forKey: "resize") == nil, "ordinary pointer motion follows immediately")
        let container = CGRect(x: 5, y: 5, width: 90, height: 90)
        panel.showElementHighlight(container.offsetBy(dx: frame.minX, dy: frame.minY), animated: true)
        view.layoutSubtreeIfNeeded()
        let resize = border?.animation(forKey: "resize") as? CAAnimationGroup
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            check(resize == nil, "Reduce Motion skips scroll transitions")
        } else {
            let paths = resize?.animations?.compactMap { ($0 as? CABasicAnimation)?.keyPath }
            check(resize?.duration == 0.09 && paths == ["position", "bounds", "cornerRadius"],
                "scrolling briefly animates both the size and position of the highlight")
        }
        check(border?.frame == container && border?.backgroundColor != nil && border?.animation(forKey: "pulse") === pulse,
            "hover fill moves with the stroke without restarting its pulse")
        var clicked: CGRect?
        view.onSelection = { clicked = $0 }
        view.handlePointer(.leftMouseDown, at: CGPoint(x: 30, y: 30))
        view.handlePointer(.leftMouseUp, at: CGPoint(x: 30, y: 30))
        check(clicked == container, "clicking during a transition captures the exact destination")
        view.setElementHighlight(nil)
        view.layoutSubtreeIfNeeded()
        check(border?.isHidden == true && border?.animationKeys()?.isEmpty != false,
            "clearing the highlight stops the pulse and resize")

        let start = ScreenshotCaptureMode.screenshot
        check(start.toggling(.ocr) == .ocr && start.toggling(.ocr).toggling(.ocr) == .screenshot,
            "Tab enters OCR and a second Tab returns to screenshot mode")
        check(start.toggling(.window) == .window && start.toggling(.window).toggling(.window) == .screenshot,
            "Space enters window mode and a second Space returns to screenshot mode")
        check(ScreenshotCaptureMode.window.toggling(.ocr) == .ocr && ScreenshotCaptureMode.ocr.toggling(.window) == .window,
            "Tab and Space switch straight across from each other's mode")
        let inspect = ScreenshotCaptureMode.inspect
        check(inspect.picksElements && !inspect.isDragSelection && ScreenshotCursor.cursor(for: inspect) === NSCursor.crosshair,
            "Inspect uses a crosshair and can inspect elements without selecting a region")
        check(inspect.toggling(.window) == inspect && inspect.toggling(.ocr) == inspect,
            "Space and Tab cannot switch out of Inspect while Option is held")
        let centered = ScreenshotCursor.cursor(for: .screenshot)
        let ocrCursor = ScreenshotCursor.cursor(for: .ocr)
        let cats = ScreenshotCursor.Gaze.allCases.map { ScreenshotCursor.cursor(for: .screenshot, gaze: $0) }
        check(Set(cats.map(ObjectIdentifier.init)).count == 9 && cats.allSatisfy {
            $0.hotSpot == CGPoint(x: 17, y: 14) && $0.image.size == CGSize(width: 34, height: 31)
        }, "nine cached cat cursors share the original click point and canvas")
        check(ocrCursor !== centered && ocrCursor.hotSpot == centered.hotSpot && ocrCursor.image.size == centered.image.size,
            "OCR keeps its own text glyph without shifting the click point")
        check(ScreenshotCursor.cursor(for: .window, gaze: .left) === centered
            && ScreenshotCursor.cursor(for: .ocr, gaze: .right) === ocrCursor,
            "window and OCR cursors do not track a region drag")

        var selections = 0
        var cancellations = 0
        view.onSelection = { _ in selections += 1 }
        view.onCancel = { cancellations += 1 }
        func mouse(_ type: NSEvent.EventType, _ point: CGPoint) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                windowNumber: panel.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
        }
        view.mouseDown(with: mouse(.leftMouseDown, CGPoint(x: 10, y: 10)))
        check(!panel.isKeyWindow && NSApp.keyWindow === previousKey, "starting a region drag does not steal keyboard focus")
        view.mouseUp(with: mouse(.leftMouseUp, CGPoint(x: 30, y: 30)))
        check(selections == 1 && cancellations == 0, "region selection works without keyboard focus")
        var windows = 0
        var picked: [CGPoint] = []
        view.onWindowCapture = { windows += 1 }
        view.onColorPick = { picked.append($0) }
        view.handlePointer(.rightMouseDown, at: CGPoint(x: 12, y: 34))
        check(picked.isEmpty, "right down does not tear down interception before button release")
        view.handlePointer(.rightMouseUp, at: CGPoint(x: 12, y: 34))
        check(picked == [CGPoint(x: 12, y: 34)] && windows == 0, "right release samples the colour and no longer captures a window")
        panel.handlePointer(.leftMouseDown, at: CGPoint(x: frame.minX + 10, y: frame.minY + 10))
        panel.handlePointer(.leftMouseDragged, at: CGPoint(x: frame.minX + 40, y: frame.minY + 40))
        panel.handlePointer(.rightMouseUp, at: CGPoint(x: frame.minX + 40, y: frame.minY + 40))
        check(picked.count == 1, "a right click mid-drag does not sample a colour")
        panel.apply(mode: .screenshot)
        var selectedRect = CGRect.zero
        view.onSelection = { selectedRect = $0 }
        panel.handlePointer(.leftMouseDown, at: CGPoint(x: frame.minX + 10, y: frame.minY + 10))
        panel.handlePointer(.leftMouseDragged, at: CGPoint(x: frame.maxX + 20, y: frame.maxY + 20))
        panel.handlePointer(.leftMouseUp, at: CGPoint(x: frame.maxX + 20, y: frame.maxY + 20))
        check(selectedRect == CGRect(x: 10, y: 10, width: 90, height: 90), "intercepted global pointer drag clamps to the starting display")

        // Hover element picking: the highlight arrives in AppKit global space and a click takes it.
        let local = { (x: CGFloat, y: CGFloat) in CGPoint(x: frame.minX + x, y: frame.minY + y) }
        panel.handlePointer(.leftMouseDown, at: local(50, 50))
        let directions: [(CGFloat, CGFloat, ScreenshotCursor.Gaze)] = [
            (53, 47, .center), (90, 50, .left), (90, 90, .downLeft), (50, 90, .down),
            (10, 90, .downRight), (10, 50, .right), (10, 10, .upRight), (50, 10, .up),
            (90, 10, .upLeft), (150, 80, .left), (50, 50, .center),
        ]
        for (x, y, expected) in directions {
            panel.handlePointer(.leftMouseDragged, at: local(x, y))
            check(view.cursor === ScreenshotCursor.cursor(for: .screenshot, gaze: expected),
                "drag to (\(x), \(y)) looks \(expected) toward the fixed origin")
        }
        panel.handlePointer(.leftMouseDragged, at: local(80, 90))
        panel.handlePointer(.leftMouseUp, at: local(80, 90))
        check(view.cursor === centered && selectedRect == CGRect(x: 50, y: 50, width: 30, height: 40),
            "mouse-up centers the pupil and preserves the exact selection bounds")
        selectedRect = .zero
        cancellations = 0
        panel.showElementHighlight(CGRect(x: frame.minX + 20, y: frame.minY + 30, width: 40, height: 25))
        panel.handlePointer(.leftMouseDown, at: local(25, 35))
        panel.handlePointer(.leftMouseDragged, at: local(27, 33))
        view.layoutSubtreeIfNeeded()
        check((border?.animation(forKey: "pulse") != nil) == (pulse != nil),
            "small movements within click tolerance preserve the hover animation setting")
        panel.handlePointer(.leftMouseUp, at: local(27, 33))
        check(selectedRect == CGRect(x: 20, y: 30, width: 40, height: 25) && cancellations == 0,
            "a click with a little jitter captures the highlighted element, converted to display-local space")

        selectedRect = .zero
        panel.showElementHighlight(CGRect(x: frame.minX + 20, y: frame.minY + 30, width: 40, height: 25))
        view.layoutSubtreeIfNeeded()
        view.setElementHighlight(container, animated: true)
        view.layoutSubtreeIfNeeded()
        panel.handlePointer(.leftMouseDown, at: local(10, 10))
        panel.handlePointer(.leftMouseDragged, at: local(30, 40))
        view.layoutSubtreeIfNeeded()
        check(border?.isHidden == false && border?.borderWidth == 2 && border?.animationKeys()?.isEmpty != false,
            "starting a drag interrupts a scroll transition and restores the steady 2-point stroke")
        panel.handlePointer(.leftMouseDragged, at: local(50, 60))
        view.layoutSubtreeIfNeeded()
        check(border?.frame == CGRect(x: 10, y: 10, width: 40, height: 50)
            && border?.borderWidth == 2 && border?.animation(forKey: "pulse") == nil,
            "resizing the dragged region keeps the border steady")
        check(panel.isDragging, "travelling past the click tolerance turns the press into a drag")
        panel.showElementHighlight(CGRect(x: frame.minX, y: frame.minY, width: 90, height: 90))
        panel.handlePointer(.leftMouseUp, at: local(50, 60))
        check(selectedRect == CGRect(x: 10, y: 10, width: 40, height: 50),
            "a drag over a highlight selects the dragged region, and a hover update mid-drag is ignored")

        selectedRect = .zero
        panel.showElementHighlight(CGRect(x: frame.minX - 50, y: frame.minY + 40, width: 100, height: 30))
        panel.handlePointer(.leftMouseDown, at: local(5, 50))
        panel.handlePointer(.leftMouseUp, at: local(5, 50))
        check(selectedRect == CGRect(x: 0, y: 40, width: 50, height: 30),
            "an element straddling the display edge is clipped to the display the click lands on")

        selectedRect = .zero
        panel.showElementHighlight(nil)
        panel.handlePointer(.leftMouseDown, at: local(40, 40))
        panel.handlePointer(.leftMouseUp, at: local(41, 40))
        check(selectedRect == .zero && cancellations == 1, "a click over nothing highlighted still cancels")

        cancellations = 0
        panel.showElementHighlight(CGRect(x: frame.minX + 20, y: frame.minY + 30, width: 0.5, height: 25))
        panel.handlePointer(.leftMouseDown, at: local(20, 40))
        panel.handlePointer(.leftMouseUp, at: local(20, 40))
        check(selectedRect == .zero && cancellations == 1, "a degenerate highlight is never captured")

        var ocrRect = CGRect.zero
        view.onSelection = { ocrRect = $0 }
        panel.apply(mode: .ocr)
        panel.showElementHighlight(CGRect(x: frame.minX + 10, y: frame.minY + 10, width: 60, height: 20))
        panel.handlePointer(.leftMouseDown, at: local(30, 20))
        panel.handlePointer(.leftMouseUp, at: local(30, 20))
        check(ocrRect == CGRect(x: 10, y: 10, width: 60, height: 20), "OCR mode reads the clicked element's text box")

        view.handlePointer(.rightMouseUp, at: CGPoint(x: 30, y: 20))
        check(picked.count == 2, "the colour picker answers a right click in OCR mode too")

        selectedRect = .zero
        view.onSelection = { selectedRect = $0 }
        windows = 0
        panel.apply(mode: .window)
        panel.showElementHighlight(CGRect(x: frame.minX + 10, y: frame.minY + 10, width: 60, height: 20))
        panel.handlePointer(.leftMouseDown, at: local(30, 20))
        panel.handlePointer(.leftMouseDragged, at: local(80, 80))
        panel.handlePointer(.leftMouseUp, at: local(80, 80))
        check(windows == 1 && selectedRect == .zero, "window mode captures the window on click and never draws a region")
        view.handlePointer(.rightMouseUp, at: CGPoint(x: 30, y: 20))
        check(picked.count == 3, "the colour picker answers a right click in window mode too")
        panel.apply(mode: .screenshot)
        cancellations = 0
        panel.handlePointer(.leftMouseDown, at: local(30, 20))
        panel.handlePointer(.leftMouseUp, at: local(30, 20))
        check(selectedRect == .zero && cancellations == 1, "leaving window mode does not resurrect its stale window box")

        cancellations = 0
        windows = 0
        picked = []
        view.setElementHighlight(target)
        panel.apply(mode: .inspect, measureFrom: local(25, 35))
        panel.handlePointer(.leftMouseDown, at: local(25, 35))
        panel.handlePointer(.leftMouseUp, at: local(25, 35))
        panel.handlePointer(.rightMouseDown, at: local(25, 35))
        panel.handlePointer(.rightMouseUp, at: local(25, 35))
        check(selectedRect == .zero && cancellations == 0 && windows == 0 && picked.isEmpty,
            "Inspect clicks neither capture, pick a color nor dismiss the overlay")
        panel.handlePointer(.leftMouseDown, at: local(25, 35))
        panel.handlePointer(.leftMouseDragged, at: local(52, 56))
        view.setElementHighlight(moved)
        view.layoutSubtreeIfNeeded()
        check(!panel.isDragging && border?.frame == moved && border?.isHidden == false,
            "Inspect follows the new hover target even while dragging")
        panel.apply(mode: .screenshot)
        panel.handlePointer(.leftMouseUp, at: local(52, 56))
        check(selectedRect == .zero && cancellations == 0,
            "releasing Option before the mouse does not complete a capture")
        panel.handlePointer(.leftMouseDown, at: local(52, 56))
        panel.handlePointer(.leftMouseUp, at: local(52, 56))
        check(selectedRect == moved, "the first new click after Inspect captures the current target")

        selectedRect = .zero
        panel.handlePointer(.leftMouseDown, at: local(10, 10))
        panel.handlePointer(.leftMouseDragged, at: local(45, 45))
        panel.apply(mode: .inspect, measureFrom: local(45, 45))
        check(!panel.isDragging && view.cursor === NSCursor.crosshair, "Inspect replaces the directional cursor mid-drag")
        view.setElementHighlight(target)
        view.layoutSubtreeIfNeeded()
        check(border?.frame == target && (border?.animation(forKey: "pulse") != nil) == (pulse != nil),
            "Inspect restores the hover animation setting after interrupting a drag")
        panel.apply(mode: .screenshot)
        check(view.cursor === centered, "leaving Inspect never restores a stale gaze")
        panel.handlePointer(.leftMouseUp, at: local(55, 55))
        panel.apply(mode: .inspect)
        panel.handlePointer(.leftMouseDown, at: local(10, 10))
        panel.handlePointer(.leftMouseDragged, at: local(35, 50))
        panel.handlePointer(.leftMouseUp, at: local(35, 50))
        check(selectedRect == .zero && cancellations == 0,
            "no stale drag or capture on a display without the Inspect anchor")
        panel.deactivate()
        check(!panel.isVisible && NSApp.keyWindow === previousKey, "dismissal leaves keyboard focus unchanged")
        print(failures == 0 ? "All screenshot interaction checks passed" : "\(failures) failures")
        exit(failures == 0 ? 0 : 1)
    }
}

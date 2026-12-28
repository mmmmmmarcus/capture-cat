import AppKit

/// Every session starts in screenshot mode; Tab toggles text recognition and Space toggles window capture.
enum ScreenshotCaptureMode: CaseIterable {
    /// Drag a region, or click the element under the pointer.
    case screenshot
    /// The same gestures, keeping only the text inside the box.
    case ocr
    /// Click the window under the pointer, or the display where there is none.
    case window
    /// Hold Option to measure without capturing.
    case inspect

    /// Pressing a mode's key again returns to screenshot mode; from any other mode it switches straight over.
    func toggling(_ target: ScreenshotCaptureMode) -> ScreenshotCaptureMode {
        guard self != .inspect else { return self }
        return self == target ? .screenshot : target
    }

    /// Whether the user draws an area, as opposed to clicking a single target.
    var isDragSelection: Bool { self == .screenshot || self == .ocr }
    var picksElements: Bool { self != .window }
}

enum ScreenshotSelectionKey: Int, CaseIterable {
    case escape = 53
    case space = 49
    case tab = 48

    var id: String { "screenshot.selection.\(rawValue)" }
}

// A key nonactivating panel still steals keyboard focus and disrupts an open menu on modifier changes.
final class ScreenshotSelectionPanel: NSPanel {
    private let selectionView: ScreenshotSelectionView

    init(screenFrame: CGRect, contentView: ScreenshotSelectionView) {
        selectionView = contentView
        super.init(
            contentRect: screenFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        level = .screenSaver
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isMovable = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        acceptsMouseMovedEvents = true
        self.contentView = contentView

        let preventsActivation = NSSelectorFromString("_setPreventsActivation:")
        if responds(to: preventsActivation) {
            perform(preventsActivation, with: NSNumber(value: true))
        }
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func activate() {
        orderFrontRegardless()
    }

    func prepareForPresentation() {
        selectionView.prepareForPresentation()
    }

    func apply(mode: ScreenshotCaptureMode, measureFrom point: CGPoint? = nil) {
        let local = point.map { CGPoint(x: $0.x - frame.minX, y: $0.y - frame.minY) }
        selectionView.apply(mode: mode, measureFrom: local)
    }

    func handlePointer(_ type: CGEventType, at globalPoint: CGPoint) {
        selectionView.handlePointer(type, at: CGPoint(x: globalPoint.x - frame.minX, y: globalPoint.y - frame.minY))
    }

    /// `globalRect` is in AppKit global space; nil clears this display's highlight.
    func showElementHighlight(_ globalRect: CGRect?, animated: Bool = false) {
        selectionView.setElementHighlight(globalRect.map {
            $0.offsetBy(dx: -frame.minX, dy: -frame.minY).intersection(selectionView.bounds)
        }, animated: animated)
    }

    var isDragging: Bool { selectionView.isDragging }

    func deactivate() {
        orderOut(nil)
    }
}

final class ScreenshotSelectionView: NSView {
    var onSelection: ((CGRect) -> Void)?
    var onColorPick: ((CGPoint) -> Void)?
    var onWindowCapture: (() -> Void)?
    var onCancel: (() -> Void)?

    private let snapshot: CGImage?
    private let roundedCorners: Bool
    private let screenFrame: CGRect
    private var mode: ScreenshotCaptureMode = .screenshot
    private var gaze: ScreenshotCursor.Gaze = .center
    var cursor: NSCursor { ScreenshotCursor.cursor(for: mode, gaze: gaze) }
    private var dragStart: CGPoint?
    private var selection: CGRect? { didSet { needsLayout = true } }
    private var dragPoint: CGPoint?
    private var measureAnchor: CGRect?
    private var measurePointer: CGPoint = .zero

    private var elementHighlight: CGRect? { didSet { needsLayout = true } }
    /// Cleared once a press travels past the click tolerance, so a drag never inherits the hovered element.
    private var pressIsClick = false
    var isDragging: Bool { dragStart != nil && !pressIsClick }
    private let selectionBorder = CALayer()
    private static let sizeLabelFontSize: CGFloat = 11
    private static let sizeLabelPadding = CGSize(width: 6, height: 2)

    init(screenFrame: CGRect, visibleFrame: CGRect, roundedCorners: Bool, snapshot: CGImage? = nil) {
        self.snapshot = snapshot
        self.roundedCorners = roundedCorners
        self.screenFrame = screenFrame
        super.init(frame: NSRect(origin: .zero, size: screenFrame.size))
        wantsLayer = true
        selectionBorder.borderWidth = 2
        selectionBorder.isHidden = true
        layer?.addSublayer(selectionBorder)
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [
                .mouseMoved, .mouseEnteredAndExited, .cursorUpdate, .activeAlways, .inVisibleRect,
            ],
            owner: self,
            userInfo: nil))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { false }
    override var needsPanelToBecomeKey: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: cursor)
    }

    override func cursorUpdate(with event: NSEvent) {
        setPointerCursor()
    }

    override func mouseMoved(with event: NSEvent) {
        setPointerCursor()
    }

    override func mouseEntered(with event: NSEvent) {
        setPointerCursor()
    }

    func prepareForPresentation() {
        refreshCursorRects()
    }

    func apply(mode: ScreenshotCaptureMode, measureFrom point: CGPoint? = nil) {
        guard mode != self.mode else { return }
        selectionBorder.removeAnimation(forKey: "resize")
        if mode == .inspect, let point {
            measureAnchor = elementHighlight ?? CGRect(origin: point, size: .zero)
            measurePointer = point
        } else {
            measureAnchor = nil
        }
        if mode != .inspect && self.mode != .inspect { elementHighlight = nil }
        self.mode = mode
        gaze = .center
        dragStart = nil
        selection = nil
        dragPoint = nil
        pressIsClick = false
        refreshCursorRects()
        needsDisplay = true
    }

    private func setPointerCursor() {
        cursor.set()
    }

    private func localPointerLocation() -> CGPoint {
        CGPoint(
            x: NSEvent.mouseLocation.x - screenFrame.minX,
            y: NSEvent.mouseLocation.y - screenFrame.minY)
    }

    /// Rebuilding the cursor rects is what stops a later pointer move from restoring the previous
    /// symbol — but AppKit drops the live pointer back to the arrow while it rebuilds, and only
    /// re-applies a rect's cursor once the pointer moves into it. A stationary pointer would sit on
    /// the arrow until the user twitched the mouse, so the cursor is set again after the rebuild has
    /// been processed as well as before it.
    private func refreshCursorRects() {
        window?.invalidateCursorRects(for: self)
        setCursorIfPointerInside()
        DispatchQueue.main.async { [weak self] in self?.setCursorIfPointerInside() }
    }

    /// NSMouseInRect, not `contains`: on the top edge the pointer's y sits exactly on `frame.maxY`,
    /// which a plain rect-contains misses.
    private func setCursorIfPointerInside() {
        guard let window, NSMouseInRect(NSEvent.mouseLocation, window.frame, false) else { return }
        setPointerCursor()
    }

    override func mouseDown(with event: NSEvent) {
        handlePointer(.leftMouseDown, at: convert(event.locationInWindow, from: nil))
    }

    override func mouseDragged(with event: NSEvent) {
        handlePointer(.leftMouseDragged, at: convert(event.locationInWindow, from: nil))
    }

    override func mouseUp(with event: NSEvent) {
        handlePointer(.leftMouseUp, at: convert(event.locationInWindow, from: nil))
    }

    override func rightMouseUp(with event: NSEvent) {
        handlePointer(.rightMouseUp, at: convert(event.locationInWindow, from: nil))
    }

    func handlePointer(_ type: CGEventType, at location: CGPoint) {
        let point = ScreenshotGeometry.clampedPoint(location, to: bounds)
        if type == .leftMouseDragged, mode == .screenshot, let dragStart {
            // Use the actual pointer even when the selection is clipped at a display edge.
            gaze = .toward(dragStart, from: location)
        } else if type == .leftMouseUp || type == .leftMouseDown {
            gaze = .center
        }
        cursor.set()
        if mode == .inspect {
            measurePointer = point
            needsDisplay = true
            return
        }
        switch type {
        case .leftMouseDown:
            guard mode.isDragSelection else { return }
            dragStart = point
            pressIsClick = true
            selection = .zero
            needsDisplay = true
        case .leftMouseDragged:
            guard mode.isDragSelection, let dragStart else { return }
            if pressIsClick, !ScreenshotElementPicker.isClick(from: dragStart, to: point) {
                pressIsClick = false
                selectionBorder.removeAnimation(forKey: "resize")
                elementHighlight = nil
            }
            selection = pressIsClick
                ? .zero : ScreenshotGeometry.selectionRect(from: dragStart, to: point, within: bounds)
            dragPoint = point
            needsDisplay = true
        case .leftMouseUp:
            if mode == .window { onWindowCapture?(); return }
            guard let dragStart else { return }
            let rect = ScreenshotGeometry.selectionRect(from: dragStart, to: point, within: bounds)
            let clicked = pressIsClick && ScreenshotElementPicker.isClick(from: dragStart, to: point)
            self.dragStart = nil
            pressIsClick = false
            selection = nil
            dragPoint = nil
            if clicked, let elementHighlight, ScreenshotGeometry.isCapturable(elementHighlight) {
                onSelection?(elementHighlight)
            } else if !clicked, ScreenshotGeometry.isCapturable(rect) {
                onSelection?(rect)
            } else {
                onCancel?()
            }
        case .rightMouseUp:
            guard dragStart == nil else { return }
            onColorPick?(point)
        default: break
        }
    }

    /// Ignored mid-drag; an empty or degenerate rect clears the highlight.
    func setElementHighlight(_ rect: CGRect?, animated: Bool = false) {
        let next = !isDragging
            ? rect.flatMap { $0.isNull || !ScreenshotGeometry.isCapturable($0) ? nil : $0.integral } : nil
        guard next != elementHighlight else { return }
        // Hit testing switches immediately. Only the visible layer travels between levels.
        if animated, next != nil, elementHighlight != nil, !selectionBorder.isHidden,
           !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            animateResize()
        } else {
            selectionBorder.removeAnimation(forKey: "resize")
        }
        elementHighlight = next
        if measureAnchor != nil { needsDisplay = true }
    }

    private func animateResize() {
        // Reverse from the current on-screen box if the previous step is still settling.
        let start = selectionBorder.presentation() ?? selectionBorder
        let group = CAAnimationGroup()
        group.duration = 0.09
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.animations = ["position", "bounds", "cornerRadius"].map { key in
            let animation = CABasicAnimation(keyPath: key)
            animation.fromValue = start.value(forKey: key)
            animation.duration = group.duration
            return animation
        }
        selectionBorder.add(group, forKey: "resize")
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if let snapshot {
            NSGraphicsContext.current?.cgContext.draw(snapshot, in: bounds)
        } else {
            drawHitSurface()
        }
        if let selection, ScreenshotGeometry.isCapturable(selection) {
            drawSelection(selection)
            if let dragPoint { drawSizeLabel(for: selection, near: dragPoint) }
        }
        if let anchor = measureAnchor, !isDragging {
            drawMeasurements(anchor, elementHighlight ?? CGRect(origin: measurePointer, size: .zero))
        }
    }

    private func drawMeasurements(_ anchor: CGRect, _ target: CGRect) {
        let ink = NSColor(srgbRed: 0.89, green: 0.10, blue: 0.30, alpha: 1)
        ink.setStroke()
        NSBezierPath(rect: anchor).stroke()
        let guides = ScreenshotMeasure.guides(anchor, target)
        if anchor == target, !anchor.isEmpty {
            drawSizeLabel(for: anchor, near: measurePointer)
        }
        var labels: [CGRect] = []
        for guide in guides {
            // Extend the nearest edge when the two boxes are diagonally separated.
            for endpoint in [guide.start, guide.end] {
                let a = ScreenshotGeometry.clampedPoint(endpoint, to: anchor)
                let b = ScreenshotGeometry.clampedPoint(endpoint, to: target)
                guard a != endpoint, b != endpoint else { continue }
                let extensionLine = NSBezierPath()
                extensionLine.setLineDash([3, 2], count: 2, phase: 0)
                extensionLine.move(to: endpoint)
                extensionLine.line(to: guide.start.y == guide.end.y
                    ? CGPoint(x: endpoint.x, y: b.y) : CGPoint(x: b.x, y: endpoint.y))
                ink.withAlphaComponent(0.8).setStroke()
                extensionLine.stroke()
            }
            let path = NSBezierPath()
            path.move(to: guide.start)
            path.line(to: guide.end)
            let horizontal = guide.start.y == guide.end.y
            for p in [guide.start, guide.end] {
                path.move(to: CGPoint(x: p.x - (horizontal ? 0 : 4), y: p.y - (horizontal ? 4 : 0)))
                path.line(to: CGPoint(x: p.x + (horizontal ? 0 : 4), y: p.y + (horizontal ? 4 : 0)))
            }
            ink.setStroke()
            path.stroke()
            let text = NSAttributedString(string: "\(Int(guide.length.rounded())) pt", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: NSColor.white])
            let size = text.size()
            let center = CGPoint(x: (guide.start.x + guide.end.x) / 2, y: (guide.start.y + guide.end.y) / 2)
            var box = CGRect(x: center.x + (horizontal ? -size.width / 2 - 5 : 7),
                             y: center.y + (horizontal ? 7 : -10), width: size.width + 10, height: 20)
            box.origin.x = max(2, min(box.minX, bounds.maxX - box.width - 2))
            box.origin.y = max(2, min(box.minY, bounds.maxY - 22))
            let step: CGFloat = box.midY > bounds.midY ? -22 : 22
            while labels.contains(where: { $0.intersects(box) }) { box.origin.y += step }
            labels.append(box)
            ink.setFill()
            NSBezierPath(roundedRect: box, xRadius: 5, yRadius: 5).fill()
            text.draw(at: CGPoint(x: box.minX + 5, y: box.midY - size.height / 2))
        }
    }

    private func drawSizeLabel(for selection: CGRect, near pointer: CGPoint) {
        let text = NSAttributedString(
            string: ScreenshotGeometry.sizeLabelText(for: selection.size),
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: Self.sizeLabelFontSize, weight: .medium),
                .foregroundColor: NSColor(Theme.Colors.screenshotSizeLabelText),
            ])
        let textSize = text.size()
        let labelSize = CGSize(
            width: ceil(textSize.width) + Self.sizeLabelPadding.width * 2,
            height: ceil(textSize.height) + Self.sizeLabelPadding.height * 2)
        let frame = ScreenshotGeometry.sizeLabelFrame(size: labelSize, pointer: pointer, within: bounds)
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setBlendMode(snapshot == nil ? .copy : .normal)
        NSColor(Theme.Colors.screenshotSizeLabelBackground).setFill()
        NSBezierPath(roundedRect: frame, xRadius: frame.height / 2, yRadius: frame.height / 2).fill()
        context.restoreGState()
        text.draw(at: CGPoint(x: frame.minX + Self.sizeLabelPadding.width, y: frame.minY + Self.sizeLabelPadding.height))
    }

    private func drawHitSurface() {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setBlendMode(.copy)
        context.setFillColor(NSColor(Theme.Colors.screenshotHitSurface).cgColor)
        context.fill(bounds)
        context.restoreGState()
    }

    private func cornerRadius(for selection: CGRect) -> CGFloat {
        guard roundedCorners else { return 0 }
        let scale = max(window?.backingScaleFactor ?? 1, 1)
        return ScreenshotGeometry.roundedCornerRadius(
            forPixelSize: CGSize(width: selection.width * scale, height: selection.height * scale)) / scale
    }

    override func layout() {
        super.layout()
        // Only explicit scroll transitions and the hover pulse animate.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let drag = selection.flatMap { ScreenshotGeometry.isCapturable($0) ? $0 : nil }
        guard let rect = drag ?? elementHighlight else {
            selectionBorder.isHidden = true
            selectionBorder.removeAnimation(forKey: "pulse")
            return
        }
        selectionBorder.frame = rect
        selectionBorder.cornerRadius = cornerRadius(for: rect)
        // The hover tint resizes with the border. Drag tint is drawn beneath the size label.
        selectionBorder.backgroundColor = drag == nil ? NSColor(Theme.Colors.screenshotSelectionOverlay).cgColor : nil
        selectionBorder.borderColor = NSColor(Theme.Colors.screenshotSelectionBorder).cgColor
        selectionBorder.isHidden = false

        // Removing the hover pulse exposes the layer's fixed 2-point stroke.
        if drag != nil || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            selectionBorder.removeAnimation(forKey: "pulse")
        } else if selectionBorder.animation(forKey: "pulse") == nil {
            let pulse = CABasicAnimation(keyPath: "borderWidth")
            pulse.fromValue = 1
            pulse.toValue = 3
            pulse.duration = 1
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            selectionBorder.add(pulse, forKey: "pulse")
        }
    }

    private func drawSelection(_ selection: CGRect) {
        let radius = cornerRadius(for: selection)
        let fillPath = CGPath(
            roundedRect: selection,
            cornerWidth: radius,
            cornerHeight: radius,
            transform: nil)
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setBlendMode(snapshot == nil ? .copy : .normal)
        context.setFillColor(NSColor(Theme.Colors.screenshotSelectionOverlay).cgColor)
        context.addPath(fillPath)
        context.fillPath()
        context.restoreGState()
    }
}

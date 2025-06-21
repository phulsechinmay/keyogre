// ABOUTME: Manages the dropdown overlay window that slides from the top of the screen
// ABOUTME: Handles window positioning, animations, and lifecycle for the keyboard overlay

import AppKit
import SwiftUI

class DropdownWindowManager: ObservableObject {
    private var _overlayWindow: NSWindow?
    @Published var isVisible = false
    
    // Expose overlay window for immediate hiding during space changes
    var overlayWindow: NSWindow? {
        return _overlayWindow
    }

    private let windowWidth: CGFloat = 900
    private let windowHeight: CGFloat = 550

    // Create the overlay window in applicationDidFinishLaunching for fullscreen compatibility
    func createOverlayWindow(keyEventTap: KeyEventTap) {
        guard _overlayWindow == nil else { return }

        print("KeyOgre: Creating overlay window in applicationDidFinishLaunching")

        // Create the content view with close button
        let dropdownContent = MainContentView(
            keyEventTap: keyEventTap,
            onClose: { [weak self] in
                self?.hideDropdown()
            }
        )

        // Create the hosting controller
        let hostingController = NSHostingController(rootView: dropdownContent)

        // Get the main screen
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame

        // Position window off-screen initially (will be positioned below menu bar when shown)
        let startY = screenFrame.maxY  // Off-screen above everything
        let windowX = (screenFrame.width - windowWidth) / 2

        let initialFrame = NSRect(
            x: windowX,
            y: startY,
            width: windowWidth,
            height: windowHeight
        )

        // Create window with specific configuration for fullscreen overlay
        let window = NSWindow(
            contentRect: initialFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        window.contentViewController = hostingController

        // Critical configuration for fullscreen overlay - iTerm2-style floating window
        // Use statusBar level - high enough for animations (25) but with iTerm2 collection behavior
        window.level = .statusBar
        // iTerm2's exact collection behavior: "display on the same space as the full screen window"
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        // Enable animations - remove the .none restriction
        window.animationBehavior = .documentWindow
        // iTerm2's "Pin hotkey window" behavior - prevents focus loss issues
        window.hidesOnDeactivate = false

        _overlayWindow = window
        print("KeyOgre: ✅ Overlay window created successfully with iTerm2-style configuration")
        print("KeyOgre: Window level: \(window.level.rawValue) (.statusBar)")
        print("KeyOgre: Collection behavior: \(window.collectionBehavior.rawValue)")
        print("KeyOgre: Animation behavior: \(window.animationBehavior.rawValue)")
        print("KeyOgre: Hides on deactivate: \(window.hidesOnDeactivate)")
    }

    func showDropdown(keyEventTap: KeyEventTap) {
        print("KeyOgre: showDropdown called")
        guard let window = _overlayWindow else {
            print("KeyOgre: No overlay window available, creating one...")
            createOverlayWindow(keyEventTap: keyEventTap)
            guard let window = _overlayWindow else { return }
            return showDropdown(keyEventTap: keyEventTap)
        }

        guard !isVisible else {
            print("KeyOgre: Window already visible, skipping show")
            return
        }

        // Get the main screen for positioning
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame

        // Position window below menu bar, initially off-screen above
        let startY = screenFrame.maxY  // Start off-screen above everything
        let finalY = visibleFrame.maxY - windowHeight - 10  // Position below menu bar with 10px margin
        let windowX = (screenFrame.width - windowWidth) / 2

        // Set initial position (off-screen)
        window.setFrame(
            NSRect(x: windowX, y: startY, width: windowWidth, height: windowHeight), display: false)

        // Show window and activate app to bring it into focus
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        isVisible = true
        
        // Pin window to current space by removing canJoinAllSpaces while visible
        // This prevents the window from following space changes
        window.collectionBehavior = [.fullScreenAuxiliary]
        
        print("KeyOgre: ✅ Window shown successfully on space with iTerm2 config")
        print("KeyOgre: Final position: x=\(windowX), y=\(finalY)")
        print("KeyOgre: Window on screen: \(window.screen?.localizedName ?? "unknown")")
        print("KeyOgre: Collection behavior updated to pin to current space: \(window.collectionBehavior.rawValue)")

        // Animate slide down
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().setFrame(
                NSRect(x: windowX, y: finalY, width: windowWidth, height: windowHeight),
                display: true
            )
        }
    }

    func hideDropdown() {
        print("KeyOgre: hideDropdown called")
        guard let window = _overlayWindow, isVisible else {
            print("KeyOgre: No window to hide or already hidden")
            return
        }

        isVisible = false
        let currentFrame = window.frame
        // Hide to off-screen position above everything (same as initial position)
        let finalY = NSScreen.main?.frame.maxY ?? currentFrame.maxY

        print("KeyOgre: Starting hide animation from \(currentFrame.minY) to \(finalY)")

        // Animate slide up
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.3
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            window.animator().setFrame(
                NSRect(
                    x: currentFrame.minX, y: finalY, width: currentFrame.width,
                    height: currentFrame.height),
                display: true
            )
        }) { [weak self] in
            print("KeyOgre: Hide animation completed")
            
            // Restore original collection behavior for next show
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            print("KeyOgre: Collection behavior restored for next show: \(window.collectionBehavior.rawValue)")
            
            // Hide window but keep it available for reuse (critical for fullscreen overlay)
            window.orderOut(nil)
        }
    }

    func toggleDropdown(keyEventTap: KeyEventTap) {
        print("KeyOgre: toggleDropdown called - isVisible: \(isVisible)")

        if isVisible {
            print("KeyOgre: Hiding dropdown...")
            hideDropdown()
        } else {
            print("KeyOgre: Showing dropdown...")
            showDropdown(keyEventTap: keyEventTap)
        }
    }
}


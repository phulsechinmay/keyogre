// ABOUTME: Manages the dropdown overlay window that slides from the top of the screen
// ABOUTME: Handles window positioning, animations, and lifecycle for the keyboard overlay

import AppKit
import SwiftUI

/*
 * DropdownWindowManager - Advanced Overlay Window Management
 * 
 * This class handles a complex overlay window that needs to:
 * 1. Appear over fullscreen applications (like iTerm2's hotkey window)
 * 2. Stay under menu bar dropdowns to maintain system usability
 * 3. Handle space transitions gracefully without visual artifacts
 * 4. Provide smooth slide-in/slide-out animations
 * 
 * Key Technical Challenges Solved:
 * 
 * FULLSCREEN COMPATIBILITY:
 * - Uses iTerm2's proven approach: .statusBar level + .fullScreenAuxiliary collection behavior
 * - Window created in AppDelegate.applicationDidFinishLaunching for proper overlay context
 * - Collection behavior dynamically adjusted to prevent unwanted space-following
 * 
 * SPACE MANAGEMENT:
 * - Initially: [.canJoinAllSpaces, .fullScreenAuxiliary] for cross-space availability
 * - When shown: [.fullScreenAuxiliary] only to pin window to current space
 * - When hidden: Restored to [.canJoinAllSpaces, .fullScreenAuxiliary] for next show
 * 
 * ANIMATION SYSTEM:
 * - .statusBar level (25) provides reliable compositor support for animations
 * - .documentWindow animation behavior enables smooth Core Animation transitions
 * - Positioned below menu bar using screen.visibleFrame to avoid overlap
 * 
 * WINDOW LIFECYCLE:
 * - Window persists in memory for fast show/hide (critical for overlay performance)
 * - State synchronization between DropdownWindowManager.isVisible and AppDelegate state
 * - Immediate hiding support for space transitions without visual artifacts
 */

class DropdownWindowManager: ObservableObject {
    private var _overlayWindow: NSWindow?
    @Published var isVisible = false
    
    // Expose overlay window for immediate hiding during space changes
    var overlayWindow: NSWindow? {
        return _overlayWindow
    }

    private let windowWidth: CGFloat = 1100
    private let windowHeight: CGFloat = 550

    // MARK: - Window Creation
    // Creates the overlay window with iTerm2-style configuration for fullscreen compatibility
    func createOverlayWindow(keyEventTap: KeyEventTap) {
        guard _overlayWindow == nil else { return }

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
    }

    // MARK: - Window Show/Hide
    /*
     * showDropdown - Displays overlay window with space-pinning behavior
     * 
     * Key behaviors:
     * 1. Positions window below menu bar using screen.visibleFrame (not screen.frame)
     * 2. Removes .canJoinAllSpaces during show to pin window to current space
     * 3. Uses smooth slide-down animation from off-screen position
     * 4. Activates app to ensure proper focus and visibility over fullscreen apps
     */
    func showDropdown(keyEventTap: KeyEventTap) {
        guard let window = _overlayWindow else {
            createOverlayWindow(keyEventTap: keyEventTap)
            guard let window = _overlayWindow else { return }
            return showDropdown(keyEventTap: keyEventTap)
        }

        guard !isVisible else { return }

        // Calculate positioning - use visibleFrame to stay below menu bar
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame

        let startY = screenFrame.maxY  // Start off-screen above everything
        let finalY = visibleFrame.maxY - windowHeight - 10  // Position below menu bar
        let windowX = (screenFrame.width - windowWidth) / 2

        // Set initial off-screen position
        window.setFrame(
            NSRect(x: windowX, y: startY, width: windowWidth, height: windowHeight), display: false)

        // Make window visible and activate app for fullscreen compatibility
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        isVisible = true
        
        // CRITICAL: Pin window to current space by removing canJoinAllSpaces
        // This prevents the window from appearing on other spaces when user swipes
        window.collectionBehavior = [.fullScreenAuxiliary]

        // Smooth slide-down animation
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().setFrame(
                NSRect(x: windowX, y: finalY, width: windowWidth, height: windowHeight),
                display: true
            )
        }
    }

    /*
     * hideDropdown - Hides overlay window with smooth animation and state restoration
     * 
     * Key behaviors:
     * 1. Animates window off-screen using slide-up motion
     * 2. Restores .canJoinAllSpaces collection behavior for next show
     * 3. Keeps window in memory (orderOut vs close) for fast re-showing
     * 4. Updates isVisible state for proper toggle behavior
     */
    func hideDropdown() {
        guard let window = _overlayWindow, isVisible else { return }

        isVisible = false
        let currentFrame = window.frame
        let finalY = NSScreen.main?.frame.maxY ?? currentFrame.maxY

        // Smooth slide-up animation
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
            // CRITICAL: Restore canJoinAllSpaces so window can appear on any space next time
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            
            // Keep window in memory for fast re-showing (orderOut vs close)
            window.orderOut(nil)
        }
    }

    // MARK: - Public Interface
    /*
     * toggleDropdown - Main entry point for hotkey-triggered show/hide
     * 
     * Simple state-based toggle that delegates to showDropdown/hideDropdown
     * which handle all the complex overlay window management logic
     */
    func toggleDropdown(keyEventTap: KeyEventTap) {
        if isVisible {
            hideDropdown()
        } else {
            showDropdown(keyEventTap: keyEventTap)
        }
    }
}


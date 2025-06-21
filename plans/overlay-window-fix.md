# Overlay Window Fullscreen Compatibility Fix Plan

## 🔍 **Problem Analysis**

**Issue**: KeyOgre randomly stops showing/hiding on fullscreen apps and only works when switching to desktop.

**Root Causes Identified**:

1. **Incomplete iTerm2-style Configuration**: Research shows iTerm2 solves this exact problem with specific window configuration patterns we're not using
2. **Missing "Floating Window" Behavior**: iTerm2's success comes from explicitly configuring windows to "appear over other apps' full screen windows"
3. **Space-Unaware Window Management**: We don't properly handle the "All Spaces" behavior that iTerm2 requires for fullscreen compatibility
4. **No Pin/Focus Management**: iTerm2 uses "Pin hotkey window" to prevent focus loss issues that can break overlay behavior

## 📚 **iTerm2 Research References**

**Primary Sources Used**:
- [iTerm2 Hotkey Documentation](https://iterm2.com/documentation-hotkey.html) - Official hotkey window configuration
- [iTerm2 slide down over full screen app - Stack Overflow](https://stackoverflow.com/questions/30456472/iterm2-slide-down-over-full-screen-app) - Specific fullscreen overlay techniques
- [How can I prevent the iTerm2 hotkey window from losing focus? - Super User](https://superuser.com/questions/1100918/how-can-i-prevent-the-iterm2-hotkey-window-from-losing-focus) - Focus management patterns
- [iTerm2 GitLab Issues](https://gitlab.com/gnachman/iterm2/-/issues/10326) - Menu bar access with floating windows
- [NSWindowCollectionBehaviorFullScreenAuxiliary Documentation](https://developer.apple.com/documentation/appkit/nswindowcollectionbehavior/nswindowcollectionbehaviorfullscreenauxiliary) - Apple's official documentation

**Key iTerm2 Implementation Insights**:
- [iTerm2 Source Code](https://github.com/gnachman/iTerm2/blob/master/sources/PseudoTerminal.m) - Window collection behavior implementation
- [iTerm2 Advanced Settings](https://github.com/gnachman/iTerm2/blob/master/sources/iTermAdvancedSettingsModel.m) - Window cycling and floating window logic

## 🎯 **Fix Options (Based on iTerm2 Research + Our Analysis)**

### **Option 1: iTerm2-Style Floating Window (Highest Priority)**
**Strategy**: Implement iTerm2's exact floating window configuration pattern
**Key Insights from iTerm2**:
- Uses `NSWindowCollectionBehaviorFullScreenAuxiliary` to "display on the same space as the full screen window"
- Requires "All Spaces" setting (our `.canJoinAllSpaces`)
- Floating windows "overlap the dock" (suggests specific window level)
- "Pin hotkey window" prevents focus loss issues

**Implementation**:
```swift
// iTerm2-inspired configuration
window.level = NSWindow.Level.floating  // Overlap dock like iTerm2
window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
window.hidesOnDeactivate = false  // "Pin" behavior
```
**Benefits**: Proven to work reliably across all fullscreen apps
**Risk**: Low - well-tested approach

### **Option 2: Dynamic Window Recreation with iTerm2 Patterns**
**Strategy**: Combine fresh window creation with iTerm2's configuration
**Key Changes**:
- Recreate window on each show (our finding)
- Apply iTerm2's floating window configuration
- Add proper cleanup between recreations

**Benefits**: Eliminates stale window state + proven configuration
**Risk**: Low - combines best of both approaches

### **Option 3: Space-Aware Recovery System**
**Strategy**: Monitor workspace changes and re-establish overlay presence
**Implementation**:
- Listen for `NSWorkspaceActiveSpaceDidChangeNotification`
- Re-apply iTerm2 configuration when spaces change
- Detect and recover from "lost" window states

**Benefits**: Handles dynamic space changes proactively
**Risk**: Medium - requires careful notification handling

### **Option 4: Focus Management Enhancement**
**Strategy**: Implement iTerm2's "Pin hotkey window" equivalent
**Key iTerm2 Insight**: "Pin hotkey window (stays open on loss of keyboard focus)"
**Implementation**:
- Enhanced `hidesOnDeactivate = false`
- Custom focus retention logic
- Prevent window from being "lost" during focus changes

**Benefits**: Addresses focus-related overlay failures
**Risk**: Low - straightforward enhancement

### **Option 5: Full iTerm2 Application Pattern**
**Strategy**: Configure KeyOgre as true "floating" app like iTerm2's hotkey window mode
**Changes**:
- Add LSUIElement for agent behavior
- Implement iTerm2's complete window lifecycle
- Mirror iTerm2's space handling exactly

**Benefits**: Maximum compatibility following proven model
**Risk**: Medium - significant architectural change

## 📋 **Implementation Priority**

### **Phase 1: Core iTerm2 Configuration (Option 1)**
1. **Apply iTerm2's exact window configuration**:
   - `NSWindowCollectionBehaviorFullScreenAuxiliary` (keep - this is key to iTerm2's success)
   - `.floating` window level (matches "overlap dock" behavior)
   - `hidesOnDeactivate = false` ("pin" behavior)

2. **Add comprehensive logging** to track window state across space changes

### **Phase 2: Enhanced Reliability (Options 2+4)**
1. **Implement window recreation** as fallback
2. **Add focus management** to prevent "lost" windows
3. **Space change monitoring** for proactive recovery

### **Phase 3: Advanced Features (Options 3+5)**
1. **Full space-aware system**
2. **Consider LSUIElement** if needed

## 🧪 **Testing Strategy**

**Critical Test Cases** (based on iTerm2's known working scenarios):
- Safari fullscreen → hotkey → should appear over Safari
- Chrome fullscreen → hotkey → should appear over Chrome  
- Video fullscreen → hotkey → should appear over video
- Rapid space switching while fullscreen app open
- Multiple fullscreen apps across different spaces

**Success Criteria**:
- Works as reliably as iTerm2's hotkey window
- Maintains position across space changes
- Never "disappears" requiring desktop switch

## 📁 **Files to Modify**

1. **`DropdownWindowManager.swift`** - Apply iTerm2 window configuration
2. **`KeyOgreApp.swift`** - Add space monitoring and focus management
3. **`KeyboardShortcutsManager.swift`** - Enhanced error handling with iTerm2 patterns

## 🎯 **Why This Will Work**

**iTerm2 Research Proves**:
- `NSWindowCollectionBehaviorFullScreenAuxiliary` DOES work when configured correctly
- Floating windows CAN appear over fullscreen apps reliably
- The "Pin hotkey window" approach prevents focus-related failures
- "All Spaces" behavior is essential for fullscreen compatibility

**Our Current Issue**: We have some pieces (`.canJoinAllSpaces`, `.fullScreenAuxiliary`) but missing iTerm2's critical configuration details (window level, focus handling, proper space behavior).

This plan directly addresses the inconsistency by implementing the exact patterns that make iTerm2's overlay legendarily reliable.
#!/bin/bash

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
alfred_agent="local.alfred-at-login"
activate_settings=/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings

# Spotlight's Command-Space shortcut is symbolic hot key 64.
set_spotlight_shortcut() {
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
    "<dict><key>enabled</key><$1/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array><key>type</key><string>standard</string></dict></dict>"
  [ -x "$activate_settings" ] && "$activate_settings" -u
}

apply() {
  # Keyboard repeat rate
  defaults write NSGlobalDomain KeyRepeat -int 2
  defaults write NSGlobalDomain InitialKeyRepeat -int 15

  # Modifier key remapping (Caps Lock → Control on all keyboards)
  defaults -currentHost write -g com.apple.keyboard.modifiermapping.0-0-0 -array \
    '<dict><key>HIDKeyboardModifierMappingDst</key><integer>30064771300</integer><key>HIDKeyboardModifierMappingSrc</key><integer>30064771129</integer></dict>'

  # Mouse settings (global defaults for all mice)
  # Tracking speed - maximum (3.0 is max, 0 is slowest)
  defaults write NSGlobalDomain com.apple.mouse.scaling -float 3.0

  # Natural scrolling - enabled
  defaults write NSGlobalDomain com.apple.swipescrolldirection -bool true

  # Secondary click enabled (right-click on right side)
  defaults write com.apple.AppleMultitouchMouse MouseButtonMode -string "TwoButton"
  defaults write com.apple.driver.AppleBluetoothMultitouch.mouse MouseButtonMode -string "TwoButton"

  # Smart zoom - disabled (0 = off, 1 = on)
  defaults write com.apple.AppleMultitouchMouse MouseOneFingerDoubleTapGesture -int 0
  defaults write com.apple.driver.AppleBluetoothMultitouch.mouse MouseOneFingerDoubleTapGesture -int 0

  # Menu bar settings
  # Auto-hide menu bar (always)
  defaults write NSGlobalDomain _HIHideMenuBar -bool true
  # Show menu bar background (enabled)
  defaults write NSGlobalDomain AppleMenuBarVisibleInFullscreen -bool true

  # Dock settings
  defaults write com.apple.dock tilesize -int 49
  defaults write com.apple.dock magnification -bool true
  defaults write com.apple.dock largesize -int 103
  defaults write com.apple.dock autohide -bool true

  # Free Command-Space for Alfred by turning off Spotlight's shortcut
  set_spotlight_shortcut false

  # Restart Dock and SystemUIServer to apply changes
  killall Dock
  killall SystemUIServer

  # Ghostty macOS-specific config (overrides ~/.config/ghostty/config)
  ghostty_dir="$HOME/Library/Application Support/com.mitchellh.ghostty"
  mkdir -p "$ghostty_dir"
  cat > "$ghostty_dir/config" << 'EOF'
font-size = 20
EOF

  # Open Alfred at login. Copied rather than linked so launchd reads a plain
  # file; reloading it opens Alfred in the background if it isn't running.
  mkdir -p "$HOME/Library/LaunchAgents"
  cp "$script_dir/LaunchAgents/$alfred_agent.plist" "$HOME/Library/LaunchAgents/"
  launchctl bootout "gui/$(id -u)/$alfred_agent" 2>/dev/null
  launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/$alfred_agent.plist"
}

reset() {
  # Reset keyboard repeat rate to system defaults
  defaults delete NSGlobalDomain KeyRepeat 2>/dev/null
  defaults delete NSGlobalDomain InitialKeyRepeat 2>/dev/null

  # Remove modifier key remapping
  defaults -currentHost delete -g com.apple.keyboard.modifiermapping.0-0-0 2>/dev/null

  # Reset mouse settings
  defaults delete NSGlobalDomain com.apple.mouse.scaling 2>/dev/null
  defaults delete NSGlobalDomain com.apple.swipescrolldirection 2>/dev/null
  defaults delete com.apple.AppleMultitouchMouse MouseButtonMode 2>/dev/null
  defaults delete com.apple.driver.AppleBluetoothMultitouch.mouse MouseButtonMode 2>/dev/null
  defaults delete com.apple.AppleMultitouchMouse MouseOneFingerDoubleTapGesture 2>/dev/null
  defaults delete com.apple.driver.AppleBluetoothMultitouch.mouse MouseOneFingerDoubleTapGesture 2>/dev/null

  # Reset menu bar settings
  defaults delete NSGlobalDomain _HIHideMenuBar 2>/dev/null
  defaults delete NSGlobalDomain AppleMenuBarVisibleInFullscreen 2>/dev/null

  # Reset Dock settings
  defaults delete com.apple.dock tilesize 2>/dev/null
  defaults delete com.apple.dock magnification 2>/dev/null
  defaults delete com.apple.dock largesize 2>/dev/null
  defaults delete com.apple.dock autohide 2>/dev/null

  # Restore Spotlight's Command-Space shortcut
  set_spotlight_shortcut true

  # Restart Dock and SystemUIServer to apply changes
  killall Dock
  killall SystemUIServer

  # Remove Ghostty macOS-specific config
  rm -f "$HOME/Library/Application Support/com.mitchellh.ghostty/config"

  # Stop opening Alfred at login
  launchctl bootout "gui/$(id -u)/$alfred_agent" 2>/dev/null
  rm -f "$HOME/Library/LaunchAgents/$alfred_agent.plist"
}

case "${1:-}" in
  apply) apply ;;
  reset) reset ;;
  *)
    echo "Usage: $0 {apply|reset}" >&2
    exit 1
    ;;
esac

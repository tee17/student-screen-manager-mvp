# UI Design System Rebuild Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Establish a unified design system across all 4 views (Guardian, ParentConsole, LockShell, EyeCare) and fix 17 identified UI defects.

**Architecture:** Extract shared design tokens into a single `DesignSystem.swift` file, then refactor each view to consume tokens. Fix layout, spacing, data, and interaction issues in each view. No new features — only visual/structure fixes.

**Tech Stack:** Swift 5, SwiftUI, AppKit, compiled via `swiftc`.

**Build Command:** `cd macos && bash build_macos.sh` (runs `swiftc` on all `.swift` files in `StudentScreenManagerMac/`)

**Note on build:** The project uses a flat `swiftc` build (no Xcode project, no SPM). All `.swift` files in the directory are compiled together. Adding new files will require them to be picked up by the wildcard `"$APP_DIR"/*.swift` — confirmed working.

---

## Global Constraints

- All views must continue compiling with `swiftc` via `build_macos.sh` — no external dependencies
- All existing `GuardianEngine` method signatures and `Models.swift` types must remain unchanged (views only, no engine refactors)
- Color/spacing/shadow constants must converge to `DesignSystem.swift` — no duplicate definitions
- No feature changes — visual/structure fixes only
- Build must pass after every task

---

## File Map

| File | Status | Responsibility |
|------|--------|---------------|
| `macos/StudentScreenManagerMac/DesignSystem.swift` | **Create** | Shared color, spacing, shadow, font constants |
| `macos/StudentScreenManagerMac/GuardianView.swift` | Modify | Refactor to use DesignSystem, fix 4 issues |
| `macos/StudentScreenManagerMac/ParentConsoleView.swift` | Modify | Refactor to use DesignSystem, fix 4 issues |
| `macos/StudentScreenManagerMac/LockShellView.swift` | Modify | Refactor to use DesignSystem, fix 3 issues |
| `macos/StudentScreenManagerMac/EyeCareView.swift` | Modify | Refactor to use DesignSystem, fix 2 issues |
| `macos/StudentScreenManagerMac/WatchdogView.swift` | No change | Too simple, no UI defects |

---

### Task 1: Create DesignSystem.swift

**Files:**
- Create: `macos/StudentScreenManagerMac/DesignSystem.swift`

**Interfaces:**
- Consumes: Nothing
- Produces: Shared `DS` namespace enum with colors, spacing, shadows, card styles, font hierarchy — consumed by all 4 view files

- [ ] **Step 1: Write DesignSystem.swift**

```swift
import SwiftUI

// MARK: - Design System

enum DS {
    // MARK: - Colors

    enum Color {
        // Semantic colors (used consistently across all views)
        static let accentBlue = SwiftUI.Color(red: 0.35, green: 0.65, blue: 1.0)
        static let accentGreen = SwiftUI.Color(red: 0.2, green: 0.8, blue: 0.4)
        static let accentOrange = SwiftUI.Color(red: 1.0, green: 0.6, blue: 0.2)
        static let accentRed = SwiftUI.Color(red: 0.95, green: 0.3, blue: 0.25)
        static let accentPurple = SwiftUI.Color(red: 0.6, green: 0.4, blue: 0.9)

        // Backgrounds
        static let bgLight = SwiftUI.Color(red: 0.89, green: 0.91, blue: 0.94)
        static let bgDarkTop = SwiftUI.Color(red: 0.06, green: 0.1, blue: 0.22)
        static let bgDarkBot = SwiftUI.Color(red: 0.02, green: 0.04, blue: 0.08)

        // Cards
        static let cardLight = SwiftUI.Color.white
        static let cardDark = SwiftUI.Color(red: 0.1, green: 0.13, blue: 0.2)
        static let cardDarkInput = SwiftUI.Color(red: 0.06, green: 0.08, blue: 0.15)
        static let cardBorderDark = SwiftUI.Color.white.opacity(0.12)

        // Text
        static let textPrimaryDark = SwiftUI.Color.white
        static let textSecondaryDark = SwiftUI.Color(red: 0.75, green: 0.78, blue: 0.85)

        // Shadows
        static let shadowLight = SwiftUI.Color.black.opacity(0.12)
        static let shadowDark = SwiftUI.Color.black.opacity(0.35)
    }

    // MARK: - Spacing (8pt grid)

    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 28
        static let xxxl: CGFloat = 36
    }

    // MARK: - Corner Radius

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
    }

    // MARK: - Shadow

    enum Shadow {
        static let cardLight = SwiftUI.Color.black.opacity(0.12)
        static let cardDark = SwiftUI.Color.black.opacity(0.35)

        static func light(radius: CGFloat = 8, y: CGFloat = 3) -> some SwiftUI.ViewModifier {
            ShadowModifier(color: cardLight, radius: radius, y: y)
        }

        static func dark(radius: CGFloat = 14, y: CGFloat = 3) -> some SwiftUI.ViewModifier {
            ShadowModifier(color: cardDark, radius: radius, y: y)
        }
    }

    // MARK: - Card Styles

    static func cardContent<P: View>(@ViewBuilder _ content: @escaping () -> P) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DS.Spacing.md)
            .background(DS.Color.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.lg))
            .shadow(color: DS.Color.shadowLight, radius: 8, y: 3)
    }
}

// MARK: - Shadow Modifier

private struct ShadowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat
    let y: CGFloat

    func body(content: Content) -> some View {
        content.shadow(color: color, radius: radius, y: y)
    }
}

// MARK: - Card Group Box Style

struct DSCardGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Spacing.md)
        .background(DS.Color.cardLight)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.lg))
        .shadow(color: DS.Color.shadowLight, radius: 6, y: 2)
    }
}

struct DSSectionGroupBoxStyle: GroupBoxStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Spacing.md)
        .background(DS.Color.cardLight)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: DS.Color.shadowLight, radius: 6, y: 2)
    }
}

// MARK: - Font Hierarchy

enum DSFont {
    static let hero = Font.system(size: 96, weight: .ultraLight, design: .default)
    static let largeTitle = Font.system(size: 42, weight: .bold)
    static let title1 = Font.system(size: 28, weight: .bold)
    static let title2 = Font.system(size: 22, weight: .bold)
    static let title3 = Font.system(size: 20, weight: .semibold)
    static let body = Font.system(size: 16, weight: .regular)
    static let bodyBold = Font.system(size: 16, weight: .bold)
    static let subheadline = Font.system(size: 14, weight: .regular)
    static let caption = Font.system(size: 12, weight: .regular)
    static let captionBold = Font.system(size: 12, weight: .bold)
    static let caption2 = Font.system(size: 10, weight: .regular)
}
```

- [ ] **Step 2: Verify build compiles**

Run: `cd macos && bash build_macos.sh`
Expected: exit 0 with "Built: .../StudentScreenManagerMac"

---

### Task 2: Refactor GuardianView — Fix 4 P0 Issues

**Files:**
- Modify: `macos/StudentScreenManagerMac/GuardianView.swift:1-386` (full file)

**Issues fixed:**
1. **Hero header too heavy** — reduce icon from 52pt to 40pt, reduce vertical padding from 24 to 16
2. **Session card data missing** — pass real data instead of empty strings; show remaining time with progress
3. **Status detail cards visually blend** — add left accent border or tinted background to differentiate the two GroupBox cards
4. **Events collapsed with no affordance** — show last 2 events by default instead of hiding all; keep the chevron for full expand

**Interfaces:**
- Consumes: `DS`, `DSColor`, `DSSpacing`, `DSRadius`, `DSCardGroupBoxStyle`
- Replaces: All private color/card constants with `DS.*` equivalents

- [ ] **Step 1: Replace all private color constants with DS imports**

Remove lines 3-7 (private let accentBlue, accentGreen, etc.) and replace all usages with `DS.Color.*`.

- [ ] **Step 2: Fix hero header weight (Issue 1)**

Reduce icon `frame(width: 52, height: 52)` → `frame(width: 40, height: 40)`. Reduce padding from `.padding(.horizontal, 28).padding(.vertical, 24)` → `.padding(.horizontal, DS.Spacing.xl).padding(.vertical, DS.Spacing.md)`.

- [ ] **Step 3: Fix session card data (Issue 2)**

Replace the empty detail2/detail3 in `sessionCard` with real data. Show "本轮使用" with `engine.currentSessionText()` in detail2, and show the countdown progress bar with remaining allowance.

- [ ] **Step 4: Fix status detail card visual blending (Issue 3)**

Add a left-side accent color border (3pt wide, colored) to each GroupBox card inside `statusDetail` so they are visually distinct from each other and from the white background.

- [ ] **Step 5: Fix event section affordance (Issue 4)**

Change `showEvents` default to `true`, show the first 2 events inline, and only collapse if the user clicks the chevron. Remove the "点击展开事件列表" placeholder — replace with actual event rows.

- [ ] **Step 6: Verify build**

Run: `cd macos && bash build_macos.sh`
Expected: exit 0

---

### Task 3: Refactor ParentConsoleView — Fix 4 Issues

**Files:**
- Modify: `macos/StudentScreenManagerMac/ParentConsoleView.swift:1-762` (full file)

**Issues fixed:**
5. **Tab bar background muddy** — replace `.white.opacity(0.8)` with `DS.Color.cardLight` and a subtle bottom shadow
6. **Overview 4-column layout too many dividers** — replace 3 dividers with vertical spacing and subtle background alternation
7. **Bottom action buttons too crowded** — reflow into 2 rows (save + unlock on top row, lock on bottom row standalone)
8. **Field widths hardcoded** — remove fixed frame widths on TextField/SecureField, use `maxWidth: .infinity` with a reasonable `idealWidth`

**Interfaces:**
- Consumes: `DS`, `DSColor`, `DSSpacing`, `DSSectionGroupBoxStyle`
- Replaces: Private color constants, `CardGroupBoxStyle`, `SectionGroupBoxStyle`

- [ ] **Step 1: Remove private color constants, import DS**

Replace lines 3-7 with DS references. Remove `CardGroupBoxStyle` and `SectionGroupBoxStyle` at bottom of file, replace usage with `DSCardGroupBoxStyle()` and `DSSectionGroupBoxStyle(color:)`.

- [ ] **Step 2: Fix tab bar background (Issue 5)**

Replace `.white.opacity(0.8)` background with `DS.Color.cardLight` and add a `shadow(color: DS.Color.shadowLight, radius: 3, y: 1)` below the tab bar.

- [ ] **Step 3: Fix overview 4-column dividers (Issue 6)**

Replace the three `Divider()` instances with `Spacer(minLength: 4)` + 2pt spacing. Keep a single `Divider()` between ring and stats, remove the rest. Apply alternating background tinting to stat columns.

- [ ] **Step 4: Fix bottom button crowding (Issue 7)**

Change `HStack(spacing: 12)` → `VStack(spacing: 12)` with `HStack(spacing: 12)` for the top two buttons (save/unlock) and a standalone row for the lock button.

- [ ] **Step 5: Fix hardcoded field widths (Issue 8)**

Remove `.frame(width: 160)`, `.frame(width: 80)`, `.frame(width: 140)`, `.frame(width: 240)` from TextFields and SecureFields. Add `.frame(maxWidth: .infinity, idealWidth: 200)` to let them grow/shrink with the window.

- [ ] **Step 6: Verify build**

Run: `cd macos && bash build_macos.sh`
Expected: exit 0

---

### Task 4: Refactor LockShellView — Fix 3 Issues

**Files:**
- Modify: `macos/StudentScreenManagerMac/LockShellView.swift:1-661` (full file)

**Issues fixed:**
9. **Parent unlock card padding asymmetric** — `.leading(12)` vs `.trailing(24)` → symmetrize to `.horizontal(20)`
10. **Quiz setup sheet fixed width 460pt** — use `.frame(minWidth: 460, maxWidth: 600)` with GeometryReader
11. **Alert overlay fixed width 460pt** — same treatment, use `minWidth`/`maxWidth`

**Interfaces:**
- Consumes: `DS`, `DSColor`, `DSSpacing`, `DSRadius`, `DSFont`
- Replaces: Private color/constant definitions at top of file
- Preserves: `ActionCard`, `QuizOptionButtonStyle` (local to this file, but refactor colors)

- [ ] **Step 1: Remove private constants, import DS**

Replace lines 3-13 (`bgDark`, `bgGradientTop`, etc.) with `DS.Color.*` equivalents.

- [ ] **Step 2: Fix parent unlock card padding (Issue 9)**

Change `.padding(.vertical, 24).padding(.trailing, 24).padding(.leading, 12)` → `.padding(DS.Spacing.xl)` with horizontal `DS.Spacing.xl`.

- [ ] **Step 3: Fix quiz setup sheet width (Issue 10)**

In `quizSetupView`, change `.frame(width: 460)` → `.frame(minWidth: 440, maxWidth: 600)`.

- [ ] **Step 4: Fix alert overlay width (Issue 11)**

In `overlayBackground`, change `.frame(width: 460)` → `.frame(minWidth: 400, maxWidth: 520)`.

- [ ] **Step 5: Refactor ActionCard to use DS colors**

Replace `cardDark`, `textPrimary`, `textSecondary`, `cardBorder`, `cardShadow` references in ActionCard with `DS.Color.*`.

- [ ] **Step 6: Verify build**

Run: `cd macos && bash build_macos.sh`
Expected: exit 0

---

### Task 5: Refactor EyeCareView — Fix 2 Issues

**Files:**
- Modify: `macos/StudentScreenManagerMac/EyeCareView.swift:1-110` (full file)

**Issues fixed:**
12. **No close button** — add "跳过" (skip) button that calls `onComplete` immediately without waiting for countdown
13. **Progress bar width hardcoded 400pt** — use relative width via GeometryReader, max 400pt

**Interfaces:**
- Consumes: `DS`, `DSColor`, `DSSpacing`, `DSFont`
- Replaces: Private color constants

- [ ] **Step 1: Remove private constants, import DS**

Replace lines 3-8 with `DS.Color.*` equivalents.

- [ ] **Step 2: Add skip button (Issue 12)**

Add an `HStack` above the countdown section with a `Button("跳过")` that calls `onComplete()`.

- [ ] **Step 3: Fix progress bar width (Issue 13)**

Remove `.frame(width: 400)` and wrap in `GeometryReader { geo in ... }` with max cap: `.frame(maxWidth: min(geo.size.width * 0.6, 400))`.

- [ ] **Step 4: Verify build**

Run: `cd macos && bash build_macos.sh`
Expected: exit 0

---

### Task 6: Fix Global Defects — Spacing, Dark Mode, Hover

**Files:**
- Modify: `macos/StudentScreenManagerMac/GuardianView.swift`
- Modify: `macos/StudentScreenManagerMac/ParentConsoleView.swift`
- Modify: `macos/StudentScreenManagerMac/LockShellView.swift`
- Modify: `macos/StudentScreenManagerMac/EyeCareView.swift`

**Issues fixed:**
14. **Inconsistent spacing** — audit all explicit padding/spacing values and converge to DS.Spacing grid
15. **Colors duplicated** — already resolved in Tasks 2-5
16. **No hover state** — add `.onHover` cursor and gentle background brightness change to buttons
17. **No dark mode support in Guardian/Parent views** — add `colorScheme` environment support for background colors; light mode uses current colors, dark mode inverts card/background

- [ ] **Step 1: Audit spacing across all 4 views**

Grep for all `padding(`, `spacing(` calls not using `DS.Spacing.*`. Replace with nearest DS.Spacing value (round to nearest 4 on 8pt grid: 16, 24, 28, 36, etc.). Leave commented mapping:
- `14` → `DS.Spacing.sm` (12)
- `16` → `DS.Spacing.md`
- `18` → `DS.Spacing.md` (16) — adjust to 16
- `20` → `DS.Spacing.lg`
- `24` → `DS.Spacing.xl`
- `28` → `DS.Spacing.xxl`
- `36` → `DS.Spacing.xxxl`

- [ ] **Step 2: Add hover state to interactive elements**

In `actionTile` (GuardianView), `configSection` buttons (ParentConsoleView), and `ActionCard` (LockShellView), add:

```swift
.onHover { hovering in
    if hovering {
        NSCursor.pointingHand.push()
    } else {
        NSCursor.pop()
    }
}
```

And a brightness animation:
```swift
.brightness(configuration.isPressed ? -0.03 : (isHovering ? 0.03 : 0))
```

- [ ] **Step 3: Add dark mode support to GuardianView and ParentConsoleView**

Wrap all background colors in:
```swift
@Environment(\.colorScheme) var colorScheme
```

Use a helper:
```swift
private func bgColor(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? DS.Color.bgDarkTop : DS.Color.bgLight
}
```

Replace explicit `Color(red: 0.89, green: 0.91, blue: 0.94)` references with this.

- [ ] **Step 4: Verify build**

Run: `cd macos && bash build_macos.sh`
Expected: exit 0

---

### Task 7: Final Build Verification

**Files:** None (verification only)

- [ ] **Step 1: Full clean build**

```bash
cd macos && \
rm -rf build && \
bash build_macos.sh
```

Expected: exit 0, "Built: .../StudentScreenManagerMac"

- [ ] **Step 2: Verify no private color constants remain**

```bash
cd macos/StudentScreenManagerMac
for f in GuardianView.swift ParentConsoleView.swift LockShellView.swift EyeCareView.swift; do
  if grep -q "^private let accent\|^private let bgDark\|^private let cardWhite\|^private let textPrimary\|^private let cardDark" "$f"; then
    echo "FAIL: $f still has private constants"
  else
    echo "PASS: $f has no private constants"
  fi
done
```

Expected: PASS for all 4 files

- [ ] **Step 3: Verify no hardcoded 460/400 widths remain in problematic places**

```bash
cd macos/StudentScreenManagerMac
rg "\.frame\(width: 46[0-9]\)" LockShellView.swift && echo "FAIL: hardcoded width in LockShellView" || echo "PASS: no hardcoded 460 widths"
rg "\.frame\(width: 40[0-9]\)" EyeCareView.swift && echo "FAIL: hardcoded width in EyeCareView" || echo "PASS: no hardcoded 400 widths"
```

Expected: PASS for both

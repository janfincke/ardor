# Research: Rest Timer UX Redesign — Compact AppBar Indicator Pattern

## Summary

The dominant pattern across top fitness apps (Strong, Hevy, RYSE) is a **two-tier rest timer**: a compact collapsed state showing timer icon + countdown digits, and an expanded state with full controls (-/+ adjust, skip, duration picker). Strong and RYSE use a full-screen modal for the expanded state; Hevy keeps it inline within exercise cards. For a Flutter AppBar trailing-slot approach, the recommended pattern is: **collapsed chip/indicator in the AppBar** (icon + MM:SS, optional circular progress halo) that **taps to open a non-modal bottom sheet** with full controls. This keeps the collapsed state subtle and glanceable while bringing expanded controls into the thumb zone, preserving context of the exercise list underneath.

---

## Findings

### 1. How Leading Fitness Apps Display Rest Timers

**Strong App** — Timer appears in the **top-left corner** of the workout screen (within the toolbar/header area), not inline. It shows a compact timer icon + countdown digits. Tapping it expands into **full-screen mode** with duration modification and a Skip button. Users can optionally set full-screen as the default. [Source](https://help.strongapp.io/article/231-rest-timer)

**Hevy App** — Timer is displayed **inline within each exercise card**, positioned "near the top of each movement, just below the custom note section." It is per-exercise configurable. Tap to adjust the rest period (any duration 5s–5min). Timer auto-triggers when a set is marked complete. Hevy also has a "satisfying checkmark animation" micro-interaction when completing a set. [Source](https://www.hevyapp.com/features/workout-rest-timer/) | [UX Highlights](https://screensdesign.com/showcase/hevy-workout-tracker-gym-log)

**RYSE App** — Timer opens in **full-screen mode** by default when triggered. In minimized mode, it becomes a **floating, draggable pill** showing timer icon + numbers that can be moved anywhere on screen. Tap the numbers to re-expand. Has a dedicated "Rest Timer Drawer" for per-exercise configuration. -/+10s adjust buttons (vs the more common 15s). [Source](https://www.ryseapp.io/help/rest-timer)

**Fitbod** — Automatically displays the "proper rest period" countdown after logging a set. Tone and/or vibration on completion. Less detailed public UX documentation available (bot-gated help center). [Source](https://fitbod.zendesk.com/hc/en-us/articles/360006340194-Rest-Timer)

**Key takeaway**: All major apps separate the timer into a collapsed/running view and an expanded/control view. Strong and RYSE both use full-screen expansion; Hevy uses inline expansion. None use an AppBar trailing slot specifically, but Strong's top-left placement is closest conceptually.

### 2. Tap-to-Expand Pattern Analysis: Bottom Sheet vs Popover vs Inline Expansion

**Thumb Zone Reality** — 49% of users rely on one-thumb operation (Hoober research). The AppBar area is in the "hard-to-reach" (yellow/red) zone for one-handed use. However, gym context is different: users typically hold phones two-handed while resting between sets, and the timer trigger is automatic — users only need to reach the AppBar for occasional adjustments. [Source](https://www.smashingmagazine.com/2020/02/design-mobile-apps-one-hand-usage/) | [Source](https://www.smashingmagazine.com/2016/11/the-golden-rules-of-mobile-navigation-design/)

**Bottom Sheet** — NN/g's definitive guide: bottom sheets are "especially suited for mobile devices" for "temporarily important information." They preserve visibility of background content, making them ideal when users need to reference the exercise list while adjusting the timer. NN/g recommends they be used for "short interactions" only — timer controls fit this description perfectly. Modal bottom sheets block background interaction; non-modal allows continued use. [Source](https://www.nngroup.com/articles/bottom-sheet/)

**Popover/Dropdown** — Best for "small actions tied to a specific UI element." Popovers should be avoided for complex tasks or critical actions. A popover anchored to the AppBar trailing slot would work for a quick +15s/-15s tap, but NOT for the full set of controls (duration picker, skip, pause/resume). Also, popovers anchored to top of screen create reachability issues on large phones. [Source](https://www.eleken.co/blog-posts/popover-ux)

**Inline Expansion (below AppBar)** — "Maintains user context without disrupting the flow" and "reduces navigation friction for quick interactions." Could push exercise list content down. However, this pattern works against the goal of saving vertical space — the whole point of moving the timer to the AppBar is to reclaim screen real estate for the exercise list. [Source](https://dev.to/diorla/choosing-between-on-page-expansion-modals-and-new-screens-in-mobile-app-design-4lc0)

**Recommendation**: **Modal bottom sheet** is the strongest option. It keeps the collapsed state compact in the AppBar, brings full controls into the thumb-friendly zone when needed, and preserves the exercise list visible in the background. Strong and RYSE both effectively use a "full screen" pattern that is functionally equivalent to a modal bottom sheet. NNG's guideline about short interactions and the NN/g observation that bottom sheets don't universally improve reachability are minor concerns mitigated by the gym context (two-handed use during rest).

### 3. Collapsed vs Expanded State Information Architecture

**Collapsed State (AppBar trailing slot)** should show:
- **Timer icon** (⏱ or clock variant) — provides immediate recognition of what the indicator is
- **Countdown digits only** (MM:SS format) — the most critical information at a glance
- **Optional: small circular progress ring** around the icon or digits — gives proportional sense of time remaining without reading digits. Strongly recommended for peripheral vision glanceability
- **Optional: subtle color shift** when ≤10 seconds remain (e.g., amber → red) — draws attention when action is imminent

**Expanded State (bottom sheet)** should show:
- **Large countdown display** — prominent, easy to read from across the room
- **Progress indicator** — circular ring or linear bar showing elapsed/total
- **-/+ adjust buttons** — 15-second increments is the industry standard (Strong, Hevy use 15s; RYSE uses 10s)
- **Skip / End Timer button** — prominent, destructive-adjacent styling
- **Pause / Resume** — for users who want to extend rest beyond the timer
- **Optional: duration preset chips** — 30s, 60s, 90s, 120s, 180s for quick reconfiguration
- **Per-exercise indicator** — label showing which exercise this timer is for

**Evidence**: Strong's collapsed state = icon + digits in top-left; expanded = full screen with duration controls + Skip. Hevy's collapsed = inline digts in exercise card; expanded = tap to adjust duration. RYSE's collapsed = floating pill with icon + digits; expanded = full screen with -/+10 and Skip. The common thread: collapsed = minimal identification + countdown; expanded = full control surface. [Source](https://help.strongapp.io/article/231-rest-timer) | [Source](https://www.ryseapp.io/help/rest-timer)

### 4. Flutter-Specific Implementation Recommendations

**Timer Display Widget**: `flutter_advanced_countdown` (pub.dev, v1.0.3) is the best-fit package. It offers:
- **Compact display style**: "Icon + time with controls" — directly maps to the AppBar trailing slot need
- **Circular display style**: Progress ring with time in center — ideal for the expanded bottom sheet view
- **Built-in pulse animation** when time is low (configurable threshold, e.g., last 15 seconds)
- **Shake animation** when timer finishes
- **Haptic/vibration feedback** support
- **Responsive sizing** with breakpoints for phone/tablet/desktop
- **Custom builder support** for complete UI control
- **CountdownTimerProvider** with imperative controller API (start/pause/resume/reset/seek)

[Source](https://pub.dev/packages/flutter_advanced_countdown)

**Expand Mechanism**: Use `showModalBottomSheet` with a custom builder. Flutter's Material Design bottom sheet supports:
- Draggable scroll control with a grab handle (Material 3)
- Fractional height constraints (e.g., `FractionallySizedBox` for ~40% screen height)
- Smooth enter/exit animations
- Scrim overlay to indicate modality

The `ExpandableBottomSheet` package could also work but adds unnecessary complexity — a standard `showModalBottomSheet` with a `StatefulBuilder` for local timer state is sufficient.

**AppBar Integration**: The collapsed timer fits into the `AppBar.actions` list as a `GestureDetector` wrapping a compact widget (e.g., a `Chip` or `Container` with `BorderRadius.circular(20)` containing `Row` of icon + `Text` digits). Set `AppBar.actionsIconTheme` or use `IconTheme` for consistent sizing.

**Alternative — Inline Expand Below AppBar**: If bottom sheet is undesirable, use an `AnimatedContainer` in a `Column` below the `AppBar`, where the container height animates between 0 and ~80px. This pushes the exercise list content down. Works well with `AnimatedSwitcher` for the content transition. However, this reclaims less vertical space than the bottom sheet approach during the collapsed state. [Source](https://api.flutter.dev/flutter/widgets/AnimatedContainer-class.html)

### 5. Visual Prominence: Attention-Grabbing vs Subtle

**Industry Patterns**:
- **Strong**: Subtle in collapsed (small text in top-left corner), attention-grabbing in full-screen (large digits, takes over screen)
- **RYSE**: Floating pill is moderately prominent (can be dragged), full-screen is max prominence
- **Hevy**: Moderately prominent inline — always visible within the exercise card, but not dominating
- **GymPulseTimer / KNTC**: Specialized interval timers use "massive digits" and "large circular progress ring" — these are timer-first apps, not workout trackers. [Source](https://gympulsetimer.com/) | [Source](https://kntctimer.com/)

**Contextual Considerations**:
- During a workout, the user's primary focus is the exercise list and set logging
- The rest timer is a **secondary** but **time-critical** piece of information
- Users need to know "is it time yet?" without breaking focus from reviewing their next exercise or logging the previous set

**Recommendation**:
- **Collapsed state**: Keep it **subtle** — monochrome or low-saturation colors that don't compete with the exercise list. Use a neutral timer icon + digits. The circular progress ring provides ambient awareness without demanding attention. Avoid pulsing or flashing in the collapsed state (this would be distracting during the majority of the countdown).
- **Low-time warning (last 10-15 seconds)**: Introduce **amber → red color shift** and **gentle pulse animation** on the collapsed indicator only in the final seconds. This is the critical moment when the user needs to be alerted. `flutter_advanced_countdown` supports this natively with `pulseThreshold` and `enablePulseAnimation`.
- **Timer completion**: Strong haptic feedback + optional sound. `flutter_advanced_countdown` supports both.
- **Expanded state**: Can be more visually prominent since the user has intentionally opened it.

**Evidence from Gym Timer project (johnmathews/gym-timer)**: Their commit history shows deliberate UX iteration — "3-color finish flash (red/yellow/green), 1s each, 4 cycles (12s)" for completion, "5s countdown dings" at 5/4/3/2/1s, and replacing a grey segment indicator with diagonal stripes "for better visibility." This confirms that the last 5-15 seconds is where visual prominence matters most. [Source](https://github.com/johnmathews/gym-timer/commit/40302c0a90410be4a47332adf50f7fc671b737cd)

### 6. UX Design Principles from Fitness App Research

**Stormotion's fitness app UX research** identifies key principles relevant to the rest timer redesign:
- **Micro-interactions**: "Small details, like a progress bar filling up or a haptic tap when completing a set, boost dopamine levels, increasing user engagement by 30%." The timer completion animation and haptic feedback directly support this.
- **The fewer taps, the better**: "If logging workouts feels bland, users are 40% more likely to abandon the app. Limit workout tracking to 3 steps." The rest timer should auto-start (already implemented) and require zero taps during normal operation — only taps for adjustments.
- **Intuitive home screen**: "Provide everything users need at a glance. Use bold, easy-to-read fonts and clear buttons." The collapsed timer digits must be legible at arm's length in a gym setting.

[Source](https://stormotion.io/blog/fitness-app-ux/)

---

## Sources

### Kept
- **Strong Help Center — About Rest Timer** (https://help.strongapp.io/article/231-rest-timer) — Primary source documenting Strong's two-tier timer UX (collapsed toolbar + full-screen expanded)
- **Hevy — Automatic Workout Rest Timer** (https://www.hevyapp.com/features/workout-rest-timer/) — Primary source documenting Hevy's inline per-exercise timer pattern with screenshots
- **RYSE — Rest Timer Help** (https://www.ryseapp.io/help/rest-timer) — Documents the floating draggable minimized timer + full-screen expanded pattern
- **NN/g — Bottom Sheets: Definition and UX Guidelines** (https://www.nngroup.com/articles/bottom-sheet/) — Definitive UX research on when and how to use bottom sheets on mobile
- **Smashing Magazine — How To Design Mobile Apps For One-Hand Usage** (https://www.smashingmagazine.com/2020/02/design-mobile-apps-one-hand-usage/) — Thumb zone research, critical for AppBar placement decision
- **Stormotion — Fitness App UI Design: Key Principles** (https://stormotion.io/blog/fitness-app-ux/) — Fitness-specific UX design principles with quantified engagement impacts
- **flutter_advanced_countdown on pub.dev** (https://pub.dev/packages/flutter_advanced_countdown) — Best-fit Flutter package with compact/circular styles and built-in pulse animations
- **johnmathews/gym-timer — Commit history** (https://github.com/johnmathews/gym-timer/) — Real-world iteration on timer visual prominence (color flashes, countdown dings, stripe indicators)
- **ScreensDesign — Hevy UI Breakdown** (https://screensdesign.com/showcase/hevy-workout-tracker-gym-log) — UX analysis of Hevy's workout screen including timer position and micro-interactions
- **Hevy — Workout Settings** (https://www.hevyapp.com/features/workout-settings/) — Documents default rest timer configuration and inline timer behavior
- **Eleken — Popover UX Guide** (https://www.eleken.co/blog-posts/popover-ux) — When popovers are appropriate vs alternatives
- **DEV Community — On-Page Expansion vs Modals vs New Screens** (https://dev.to/diorla/choosing-between-on-page-expansion-modals-and-new-screens-in-mobile-app-design-4lc0) — Decision framework for expansion patterns

### Dropped
- **Fitbod Help Center** (fitbod.zendesk.com) — Blocked by security verification bot; couldn't access full content
- **Medium blog posts on general timer UX** — Not fitness-specific, lacked primary-source authority
- **Yay!Timer / GymPulseTimer features pages** — These are standalone timer apps (not workout trackers), so their full-screen-massive-digits pattern doesn't apply to an embedded tracker context
- **Flutter SliverAppBar documentation** — Relevant but SliverAppBar is scroll-driven expand/collapse, not tap-driven; wrong interaction model for this use case
- **general mobile UX articles without fitness context** — Excluded in favor of fitness-specific or NN/g-level authoritative sources

---

## Gaps

1. **No direct screenshot/video evidence of the Strong app's collapsed timer appearance** — The help article mentions "visible in the top left corner" but the screenshot link was not loadable. The description is sufficient for pattern analysis but not for pixel-level design reference.

2. **Fitbod's rest timer UX is incompletely documented** — Their help center uses bot protection that blocked content extraction. Fitbod is one of the top 3 competitors; its pattern should be validated by installing the app or finding alternative documentation.

3. **No user testing data specific to "timer in AppBar trailing slot"** — This is a novel pattern not used by the major apps studied. The recommendations are based on extrapolation from similar patterns (Strong's top-left, RYSE's floating pill) combined with UX principles, but lack direct validation.

4. **Accessibility considerations for the collapsed timer** — The collapsed AppBar indicator needs to work with screen readers (TalkBack/VoiceOver). `flutter_advanced_countdown` mentions semantic labels but the specific accessibility pattern for a tappable countdown in the AppBar isn't covered in the sources.

5. **Apple Watch / wearable companion UX for rest timer** — Several apps (Strong, Hevy) have Apple Watch versions with their own rest timer UX. If the Flutter app plans wearable support, the timer pattern should be consistent across devices. This was not researched.

### Suggested Next Steps
- Install Strong and Hevy to capture actual screenshots of their collapsed timer states for pixel-level reference
- Prototype both the bottom sheet and inline-expand approaches in Flutter and A/B test with 2-3 gym-goers
- Validate the AppBar trailing slot pattern specifically for one-handed use on larger phones (iPhone Pro Max, Pixel 9 Pro XL)
- Research Apple Watch companion UX if wearable support is on the roadmap

---

## Concrete Recommendation

**Pattern**: Collapsed compact indicator in `AppBar.actions` trailing slot → tap opens modal bottom sheet with full controls.

**Collapsed widget**: A `GestureDetector` wrapping a `Container` (pill-shaped, `BorderRadius.circular(20)`, ~40px height) containing:
- `Icon(Icons.timer, size: 18)` 
- `SizedBox(width: 4)`
- `Text("1:42", style: monospace, fontWeight: bold)` — updates every second
- Optional: `CircularProgressIndicator` (strokeWidth: 2, size: 28) used as a background halo on the icon

**Color behavior**: 
- Normal: neutral (e.g., `Colors.grey[600]` on light theme)
- Last 15s: amber, gentle pulse via `flutter_advanced_countdown`'s built-in `pulseThreshold`
- Last 5s: red
- Completed: return to neutral, show check icon briefly

**Expanded bottom sheet** (~40% screen height):
- Large centered countdown with circular progress ring (`CountdownDisplayStyle.circular`)
- Row of -15s / Skip / Pause / +15s buttons
- Optional: preset chips row (30s, 60s, 90s, 2min, 3min)

**Reasoning**: This pattern matches Strong and RYSE's two-tier approach, keeps the collapsed state subtle and space-efficient, brings controls to thumb-friendly territory on expand, and preserves the exercise list visible in the background during the short interaction. The `flutter_advanced_countdown` package provides the core widget infrastructure with minimal custom implementation needed.

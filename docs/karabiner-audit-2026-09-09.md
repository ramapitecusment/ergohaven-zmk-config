# Karabiner audit: 2026-09-09

## Observed state

- Installed Karabiner: 16.3.0. GitHub's latest stable release is v16.3.0, published September 6, 2026. No upgrade or new software was necessary.
- Native CLI diagnostics report Accessibility and Input Monitoring approved, services running, driver connected, virtual keyboard ready, and no configuration parse error.
- Imperial44: Bluetooth, vendor 7504 / product 24926, Modify events enabled. The configured 2.4G pointing device is also enabled.
- Enabled input sources include ABC, RussianWin (Russian - PC), and Chinese Pinyin. The earlier documentation listing Kazakh was inaccurate.
- macOS's previous-input shortcut is enabled on Ctrl+Space. The old Imperial44 Alt+Shift and Win+Space mappings emitted that same shortcut.

## Language switching findings and repair

1. Synthesized Ctrl+Space can collide with application/global shortcuts. A recent user report in OpenAI's tracker describes the pet shortcut occupying Ctrl+Space. This is consistent with the reported symptom, but Computer Use denied access to the Codex UI, so this machine's pet binding was not independently inspected. The repair removes Ctrl+Space emission entirely.
2. The four Alt+Shift handlers used to_if_alone with its default 1000 ms timeout. Holding the trigger longer cancels the switch. Other key, button, and wheel events also cancel it. The timeout is now explicitly 5000 ms; cancellation by other input is retained to avoid switching language during other modifier shortcuts. Release the chord before typing.
3. Language switching now uses supported input_source_if/unless and select_input_source. Each trigger has two mutually exclusive branches: ABC -> RussianWin; anything else -> ABC. Selection happens on chord release for Alt+Shift and on Space for Win+Space. There is no separate language state variable to drift out of sync.
4. This assumes the intended everyday toggle is English/Russian. Chinese remains installed and selectable through macOS. Direct CJK input-method selection has documented macOS limitations, so extending this toggle to Chinese requires separate validation.

## Simplification and installation

- Removed 66 exact action duplicates after normalizing left/right Control or Option to the supported generic modifier. Side-specific Alt key handlers remain because their output differs.
- Count: 138 original handlers -> 72 after deduplication -> 77 with five additional native source branches.
- No third-party remapping helper, keyboard event tap, custom input-source executable, or background process was added. Runtime behavior stays in Karabiner JSON.
- Installation now requires the native linter and saves a private backup of the previous live configuration. The doctor reports installed input sources, missing required layouts, and remaining Ctrl+Space emitters.

## Remaining issues and recommendations

- **Terminal shortcuts:** Ctrl+C/D/Z and several editing shortcuts map globally to Command equivalents. This can interfere with interrupt, EOF, and shell job control in terminals, including embedded IDE terminals. Prefer narrowly scoped terminal exceptions; application-only conditions do not distinguish an IDE editor from its integrated terminal. The current configuration has no such exceptions.
- **Alt+F4:** It sends Command+W. In Chrome this closes a tab, so it is not equivalent to Windows closing a whole window. Use per-application window-close bindings if full Windows parity is required.
- **Ctrl+click scope:** The condition identifies the 2.4G mouse, not the keyboard providing Control. Control from the built-in keyboard therefore also matches. Another mouse or trackpad does not match. The earlier claim that the mouse rule is exclusively scoped to Imperial44 was too strong.
- **Alt+Esc:** The current version sends Command+grave. Previous physical tests did not establish reliable window switching; the earlier guess about pressing the wrong key was unsupported. Keep this marked unverified until an isolated hardware trace and an actual two-window test succeed.
- **IDE keymaps:** Global Command translations cannot reproduce every Windows shortcut in every IDE. For broader parity, use an IDE's supported keymap and avoid applying a second conflicting translation to the same chords.
- **Release updates:** 16.2/16.3 include wake-from-sleep and stuck-modifier fixes. They are already installed. 16.2 also adds EventViewer timestamps and rule notes, which help diagnose future timing issues. New features alone are not a reason to add more handlers.

## Verification and limits

- Official Karabiner 16.3.0 complex-modification lint passed, shell syntax checks passed, and git diff whitespace checks passed.
- A static modifier matcher compared the deduplication across 202,752 key/modifier/condition-group cases. This checks rule equivalence within each condition group, not the native event engine or every cross-group interaction.
- All 15 source/trigger branch cases (five triggers x ABC/RussianWin/Chinese) selected exactly one intended native target in static checks.
- The installed owned rule exactly matches the repository; comparison against the backup confirmed unrelated configuration stayed unchanged.
- Native diagnostics after installation show no parse error. The user confirmed the requested test in Codex (two Alt+Shift toggles and an approximately two-second hold): switching works and the pet no longer appears. Rapid repeated taps, every press/release order, and Win+Space were not separately confirmed; lint and static checks do not prove those behaviors.

## Sources

- [Karabiner release 16.3.0](https://github.com/pqrs-org/Karabiner-Elements/releases/tag/v16.3.0)
- [Release notes](https://karabiner-elements.pqrs.org/docs/releasenotes/)
- [Native input-source selection and CJK limitations](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/select-input-source/)
- [Source conditions](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/conditions/input-source/)
- [to_if_alone cancellation and timeout](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to-if-alone/)
- [Generic modifiers](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/from/modifiers/)
- [Native Alt+Tab example](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to-if-other-key-pressed/)
- [Reported Codex pet/Ctrl+Space conflict](https://github.com/openai/codex/issues/42726) (user report, not confirmation of this machine's binding)
- [OpenAI app keyboard shortcut settings](https://developers.openai.com/codex/app/commands/)

# More categories (short design)

Date: 2026-11-26. Amends D138 (cap of 4 own categories), FR-AD-9, FR-SE-2.

## Intent

The owner has all 12 *Spent* slots full (8 built-in + 4 own), so every new kind of spending lands in *Other*, which Spends, limits and Ask AI can't break down. They want real categories beyond 4 without the grid growing or any known tile moving unasked.

## Goals / non-goals / anti-goals

- **Goal:** more than 4 own categories, each a real category (grouped in Spends, Ask AI, habits), with the grid still at 12 tiles.
- **Non-goal:** reordering, pinning, or sorting by use. *Got* categories of your own.
- **Anti-goal:** any tile moving at a moment the user didn't choose; an extra tap for the 8 built-in or the first 3 own; a taller tray.

## Approaches

| Approach | Trade-off | Verdict |
|---|---|---|
| **A. Slot 12 becomes *More* when a 5th is made** | No setup; grid changes only when the user makes the 5th. The 4th own is the one that moves into the list | **Picked by owner** |
| B. User chooses which 3 stay on the grid | Right 3 stay, but adds a setting | Rejected: extra config (PLAN §2) |
| Raise the cap to 8 (4th row) | Everything one tap, but the tray grows into the keypad on small phones | Rejected in conversation |
| Name inside *Other* | No new categories, but D138 already found it can't be grouped well | Rejected |

## Design

1. **Cap:** 12 own categories in total (3 on the grid + up to 9 in *More*). *My call:* keeps Spends' category chips and the More list to one short screen; easy to change later.
2. **Exactly 4 own:** the grid looks as it does today. The "4 of your own is the most…" line becomes a quiet *New category* link that opens the same name step (FR-AD-9). Nothing moves until that save.
3. **5 or more own:** slots 9–11 hold own #1–3 (oldest first, as today). Slot 12 is a *More* tile (Hugeicons "more" glyph via `AppIcon`, label "More", plain like the other tiles, never marigold). Tapping it replaces the grid with a **More step** inside the tray, like the name step: the amount stays in the title, then the own categories #4 onward as the same 4-column tiles, oldest first, then the dashed *New* tile while under 12. *My call (planning):* tiles rather than list rows, so the step reuses `CategoryTile`, its flash and its TalkBack label, and looks like the grid it came from. Tapping a tile saves into it exactly as a grid tile does (FR-AD-5 close sequence). Back returns to the grid with the amount intact; back from a name step opened here also returns to the grid (FR-AD-9 AC-5 as today).
4. **At 12:** the *New* row is gone; one line says "12 of your own is the most. Hide one in Settings to make room."
5. **Hiding** (Settings, unchanged mechanics): the order closes up as E45 says. If extras fall back to 0, slot 12 shows own #4 as a tile again.
6. **Edit mode** (FR-AD-8) shows *More* the same way, so an entry can be moved into an extra category.
7. **Settings › Categories:** *Your own* shows "{n} of 12"; *Add a category* is there while under 12. Bringing back a hidden one checks the new cap.
8. **TalkBack:** "More categories, 3 more, button"; each list row reads like a tile ("Save 250 rupees in Gym").
9. **Unchanged:** data model (no migration; own categories are already rows), habits / *your usual*, Spends, Ask AI, backup.

## Left to the builder

- Exact copy goes through `design-content`; the More step's layout follows the name step's.
- Docs in the same change: SPEC (BR-11, FR-AD-9, FR-SE-2, E45), UI_DESIGN tray section, a DECISIONS row superseding D138's cap, mockup 33 note.
- Tests: the cap at 4/5/12, the 4-exactly link, the slot-12 swap and swap-back after hiding, edit mode, `TestWindows` sizes, 2× text.

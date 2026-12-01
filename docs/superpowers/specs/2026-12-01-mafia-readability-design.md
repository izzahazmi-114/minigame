# Mafia readability: design (small change)

**Why:** the user could not read Mafia's host notebook, vote screen and
game-over screen: white text on a light grey day sky (about 1.9 : 1), and
dark-red Mafia-team names on dark backgrounds.

**Goal:** every Mafia text colour reaches at least 4.5 : 1 contrast against
the background it sits on. **Non-goal:** any change to Werewolf's look.

**Approaches:** (1, chosen) darker Mafia day sky, brighter team text
colours and a Mafia-tinted notebook, all through the Mafia theme;
(2) put dark text on the light day sky instead — rejected, it would need a
second text colour scheme across every shared screen.

**Changes (Mafia theme only):**
- Day sky `#37474F → #263238 → #15191C`.
- Team text colours: Mafia team `#FFABA5`, town `#A5D6A7` (Werewolf keeps
  its current team colours).
- Notebook sheet background from the theme: Mafia `#1A1014`, Werewolf
  keeps `#14183A`.
- A test computes WCAG contrast for white text on every Mafia sky colour
  and for each team text colour on the notebook and night backgrounds.

**Left to the builder:** exact wiring of the theme colours.

**Follow-up (user request):** Werewolf's bright day sky had the same
problem (white text 1.6 : 1 on `#FFC371`). Werewolf now uses a deeper
sunset `#7A3E1D → #5A2E16 → #2E1A0E` and the same light team text colours
(Tanner `#D7CCC8`); the contrast test covers both themes.

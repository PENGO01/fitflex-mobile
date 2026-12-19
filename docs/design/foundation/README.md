# FitFlex Africa foundation

The December 2026 brand, applied once at the root so every screen picks it up:
colours, type, marks, motion, icons and shared components. No route, request,
price or business rule changes. It replaces the colour and logo parts of
`docs/design/light-system`; the layout work there still stands.

## Five rules

1. **Lime is the way in.** The pass, the one button that moves you forward,
   and today. Nothing else. Choosing (tabs, chips) is ink.
2. **One mark per setting.** The symbol or the word, never both.
   Symbol: app icon, splash. FITFLEX: app bar. FITFLEX AFRICA: sign in.
3. **Press it, it is a pill.** Cards 20, the lime card 24.
4. **One typeface, one icon family.** Plus Jakarta Sans, Lucide.
5. **Today is lime, done is solid, the rest is still yours.** The week, the
   activity bars and the visits on the pass all read the same way.

## Where things live

| What | Where |
| --- | --- |
| Colours, type, radii, motion, both themes | `lib/shared/design_tokens.dart` |
| Status colours | `lib/shared/tone_theme.dart` |
| Icons (Lucide names, see lucide.dev) | `lib/shared/ff_icons.dart` |
| Marks: `FFBrandMark(FFMark.word, height: 18)` | `lib/shared/components/ff_wordmark.dart` |
| Visits as cuts: `FFVisitCuts(total: 18, used: 7)` | `lib/shared/components/ff_visit_cuts.dart` |
| The Cut, the opening animation | `lib/shared/splash/kinetic_splash.dart` |
| App icons, redrawn by one script | `tool/brand/gen_icons.py` |

## Colour

| Role | Light | Dark |
| --- | --- | --- |
| Page | `#EEEEEA` | `#090A0A` |
| Card | `#FFFFFF` | `#151716` |
| Raised | `#E3E3DE` | `#1F2221` |
| Text | `#090A0A` | `#F4F5F2` |
| Second text | `#585D5A` | `#A3ABA6` |
| Lime, always with black text | `#D4EF68` | `#D4EF68` |

## Taking it off

Everything is in this branch's commits; nothing is stored on a phone or a
server. Reverting the merge brings the old look back.

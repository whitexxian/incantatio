# Memory seal HUD brief

- Subject: Four 80px memory slots with connected original bindrunes; current selection, empty and hover states remain clear.
- Style references: Existing academy dark violet, aged brass and restrained teal. Existing separate rune alphabet is replaced only in the adventure slots.
- Proportions: One compact vertical connected seal per spell, no detached letters or arrows.
- Size: 32×32 native seal, 64×64 nearest display inside an 80px slot. 7×7 authored word components; 40×40 native slot skins at 2×.
- Palette: Seven locked opaque colours plus transparency; no antialiasing.
- View: Flat UI.
- Mood: Quiet engraved magical instrument, clear active state.
- Target: Godot 4.7 TextureRect and StyleBoxTexture; native pixel-art-ui backend.
- Defaults: Native backend, top-left selective highlights, no animation, no added captions.

## Done

- [ ] Four 80px slots keep the previous centre positions and empty-hand action.
- [ ] Unselected frames have reduced visual weight; selected state stays visible.
- [ ] Each spell is one connected pixel cluster with common outer contour/spine.
- [ ] Actual token order affects the connected form; all 33 original words supported.
- [ ] Hover retains original phrase, translated meaning and authoritative situational mana cost.
- [ ] Actual GPU full-game before/after and long-spell/empty/input checks completed; status icon layout unchanged.

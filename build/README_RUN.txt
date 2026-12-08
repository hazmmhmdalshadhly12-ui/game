THE LAST SIN: The Sin-Eater — Vertical Slice (playable build)
=============================================================
Branch: migration/godot-prototype  ·  Godot 4.6-stable  ·  Compatibility renderer (OpenGL 3.3)

WHAT THIS IS
------------
A complete, playable investigation slice: main menu -> intro -> the full
Blackthorne village (9 landmarks, 6 enterable interiors) -> talk to the
five canon villagers -> gather evidence -> read your ledger -> DRAW LINES
between evidence -> form INSIGHTS -> reach the story conclusion -> walk
out through the moor gate to end the slice. Save/Continue supported.

HOW TO RUN (no editor needed)
-----------------------------
WINDOWS: double-click  TLS_Windows_x86_64.exe
  - If SmartScreen asks, choose "More info" -> "Run anyway"
    (unsigned open-source build).
LINUX:   ./TLS_Linux.x86_64   (chmod +x if needed)

CONTROLS
--------
  WASD / Arrow keys .... walk            Shift (hold) .... run
  Mouse ................ third-person camera
  E .................... interact: doors, drawers, signs, evidence,
                         talk to villagers
  F .................... examine a piece of evidence closely
                         (unlocks the deep detail via Investigation)
  J .................... Investigation Ledger (journal)
                           - Evidence tab: list/filter/examine
                           - "Draw a line..." = LINK two pieces of
                             evidence (needs Deduction; valid pairs
                             form INSIGHTS)
                           - People & Events = memory recap
                           - Notes = write your own conclusions
  K .................... Skills panel (Observation / Investigation /
                         Deduction / Memory / Dialogue Insight)
  I .................... The Satchel (inventory)
  P .................... Pause: Resume / Journal / Settings / Save /
                         Load / Main Menu
  1..9 ................. choose a dialogue option (during conversation)
  Esc .................. release / recapture the mouse

SETTINGS (main menu or pause)
-----------------------------
  Master volume · mouse sensitivity · graphics Low/Medium
  (Low = fog off + no shadows + dimmer ambient — tuned for Intel
  HD Graphics 4000) · resolution · fullscreen. Saved automatically.

PROGRESSION NOTES
-----------------
  - The moor gate at the south end is the slice ending: it opens only
    once the case has spoken (you have formed an INSIGHT).
  - Hidden scene clues appear as your Observation skill grows.
  - Some doors stay locked until conversations set story flags.
  - "Write the ledger" saves everything: evidence, links, insights,
    skills, conversations, your position. Continue restores it all.

KNOWN LIMITATIONS (honest list)
-------------------------------
  - NPC bodies are placeholder capsules (the dialogue systems are real;
    models are pending from the character pipeline).
  - Edmund's animations are procedural (the repo's imported FBX anims are
    low-amplitude test captures); no foot IK — minor foot slide on ramps.
  - Village doors reset closed after loading a save (collected evidence
    does NOT reset).
  - The Windows build was produced by cross-export from Linux with the
    official Godot 4.6 templates and was not executed on a Windows
    machine in this sandbox (no Windows host available).

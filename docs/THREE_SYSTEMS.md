# Three systems: the sides, being read, and witnesses

Asked for on 31 December 2026. Built in this order, each tested and committed before the next.

1. **The sides act by themselves** (`core/world/Moves.gd`). A side says or shows what it means to do on a floor. Win that floor in time and it does not happen; otherwise it does, or fails by itself. One at a time, no new window.
2. **They read you.** Everybody keeps count of what the Master does in a kind of situation and acts on what they expect, before the Master decides. Every such act has a reason that can be read. Being wrong about the Master weighs more than being right, so nobody is judged for ever.
3. **Only witnesses.** What happened in a fight is known from those who came back. They were not everywhere, and they are who they are. Numbers the player needs to play (who is dead, who is hurt, what was won) are never hidden or wrong.

For all three: only new accounts or accounts with a history where it needs one, old saves load, chance only from `DeterministicStream`, nothing that has to be managed every day.

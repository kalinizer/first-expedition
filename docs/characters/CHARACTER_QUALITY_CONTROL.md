# What is checked, and by whom

**By the suite** (`x_dna`, `x_portraits`, `x_screens`)
- Genes survive being written, copied and saved. Damaged texts are refused.
- Every hairstyle, beard, outfit and mood builds whole with extreme genes. The same person comes out the same twice.
- Twelve recruits, no two lookalikes (`FaceGenes.apart`).
- Designing a face changes neither age nor marks. Without the library the old painter takes over.
- The designer fits the smallest screen with normal and larger text.

**Only by eye.** No test can tell whether a face is good. After changing shapes, hair or shading, look at (`godot --path . --script res://tests/Crowd.gd -- <crowd|moods|sliders|cast|hair|outfits> <out.png> [seed]`):
- a crowd, for sameness and for hair poking through
- one person in every mood, at card size
- every slider at both ends, on a man and a woman. This is how the twisted jaws were found
- a dead person on their page

**Known weak spots**
- An eye squeezed shut (the "hurt" mood) is muddy up close: the lid bulges through the lashes.
- Curly hair and the braid are still simple shapes. Tied-back hair ends in a rather even line at the forehead.
- Shoulder plates sit low in the picture, so small cards show only their top edge.
- Brows can touch the lids at the far ends of their sliders.
- Eyes, nose and mouth sliders are gentler than the ones for the head.

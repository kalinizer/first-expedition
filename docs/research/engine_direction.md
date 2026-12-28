# Drawing people nobody has seen before: which engine, and why

The question was whether to build our own engine so that no two recruits look alike. The answer built here: **stay in Godot, and write one small painter inside it.**

## What was weighed
| Way | What speaks for it | What speaks against it here |
|---|---|---|
| Our own engine | Total control | Years of work on windows, input, sound, text and phone drivers before the first face. [Developers who did it list the same costs](https://gamedeveloper.com/programming/real-reasons-not-to-build-custom-game-engines-in-2024). Nothing in this game needs it |
| Pictures from an image model | Fast, rich | The same person has to come back in eight moods, hurt, older and dead, and stay the same person. Also a disclosure question on stores, and the look the owner calls generic |
| Hand-drawn parts, mixed | Clean, one artist's hand | Parts become recognisable after twenty people. We had this: 14 faces |
| 3D heads (VRoid, MPFB, Character Creator) | Any angle and light | A second art pipeline and style beside the pixels, for a picture that never turns |
| **A painter in shaders, from numbers** | Every face is a few dozen numbers, so it costs nothing to store, ages, scars and mourns with its owner, and follows the seed | Beauty has to be tuned by eye, over many faces. Odd ones appear |

## How it works
Numbers for a face (`core/hero/FaceGenes.gd`) become shapes (`render/portrait/FaceSketch.gd`, on a worker thread). `PortraitStudio.gd` lays brush strokes over them, large ones first and
small ones where detail is, after the idea in Hertzmann's 1998 paper on painting with strokes of several sizes. The last pass adds pencil and [hatching that follows the tone](https://gfx.cs.princeton.edu/proj/hatching/hatching.pdf). The result is read
back once and kept as a normal texture, so a face on screen costs the same as any picture.

- **No compute shaders.** Strokes are placed in a vertex shader over an instanced mesh. That also runs on the phones where compute support is poor, and nothing here needs more.
- **Different is not the same as memorable.** Compton calls it the ten thousand bowls of oatmeal: each is unique, nobody can tell. So large things vary first: head shape, hair outline, one mark.
- Cost on an M2: about 7 ms a sketch, away from the main thread, and 32 finished portraits in 0.6 to 1.5 s. **Not measured on a phone.**

## Stories, the same thought
Research on finding stories in simulations ([Felt](https://mkremins.github.io/publications/Felt_SimpleStorySifter), [Winnow](https://doi.org/10.1609/aiide.v17i1.18903), [Select the Unexpected](https://mkremins.github.io/publications/StU_ICIDS2022.pdf)) agrees that
events are cheap and choosing which to tell is the work. The memories in the dossier are a small version. A real sifter is the best next step for attachment, and is not built.

## Doubts
- The painted face and the 128 pixel body share genes for hair, colour and marks, but not the exact shape of a face.
- A system in which enemies remember you may touch [Warner's Nemesis patent](https://www.gamesradar.com/games/not-content-with-killing-the-lord-of-the-rings-and-wonder-woman-studio-warner-bros-may-lock-its-brilliant-nemesis-system-away-in-patent-jail-for-another-11-years). We have no such enemies. Ask a lawyer before adding any.

"""Materials. A drawing may only use these colours: each one is a step of a ramp, and the game swaps whole ramps to dress people
differently. Steps run 0 (outline and deepest shadow), 1 (shadow), 2 (the colour itself), 3 (lit), 4 (glint or edge light).
Shadows lean to blue and violet, lights to yellow, so a ramp never just goes grey."""
import numpy as np

INK = '0e0b14'
RAMPS = dict(
    skin=['5a2c33', 'c4826a', 'e8b58f', 'f3cba4', 'fbdcb8'],
    hair=['14111f', '1d1a2c', '2b2840', '4a486c', '7c7cab'],
    cloth=['121722', '1e2836', '33444d', '4c6266', '7b9693'],        # the coat, robe or tunic
    under=['1f1218', '3b2224', '61392e', '8d5b3d', 'bd8a58'],        # what is worn below it
    accent=['2a0f1c', '521a28', '86282f', 'b8443a', 'e0705a'],       # lining, scarf, sash
    lea=['1a1014', '2f1c20', '4a2f2c', '6d4a3c', '9a7056'],          # boots, belts, gloves
    steel=['20243a', '4c5570', '7f8ba5', 'b7c4d6', 'eef6ff'],
    gold=['4a3020', '7a5530', 'b08a4a', 'e0bc6c', 'fdeab0'],
    glow=['1f4fae', '3f8ce8', '6cc0ff', 'b4e4ff', 'f6fdff'],         # blades, runes, eyes
)
NAMES = ['ink'] + ['%s%d' % (r, i) for r in RAMPS for i in range(5)] + ['blood', 'gore']
HEX = [INK] + [c for r in RAMPS.values() for c in r] + ['8a1420', '4a0a14']
RGB = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in HEX], np.uint8)
ID = {n: i for i, n in enumerate(NAMES)}
RAMP_OF = np.array([-1] + [r for r in range(len(RAMPS)) for _ in range(5)] + [-1, -1])
STEP_OF = np.array([0] + [i for _ in RAMPS for i in range(5)] + [0, 0])
DARK = np.array([i if RAMP_OF[i] < 0 else i - STEP_OF[i] for i in range(len(HEX))])


class _M:
    """M.cloth[2] is a colour string for the pen."""
    def __getattr__(self, k):
        return RAMPS[k]


M = _M()

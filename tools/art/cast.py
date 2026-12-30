"""Who and what gets baked: part name -> how to draw it. The names are the ones the game asks for (ModularSpriteAssembler.hero_layers,
data/floors_1_20.json). A name ending in _slim is the same thing on the woman's build, _gob on a goblin's.

A part is (draw(pen, skel), build, options). options: snap=True quantises the pose, so frames that look alike are stored once (heads and
weapons: they only move and turn); face=Style stamps eyes and mouth; borrow='name' uses another part's pictures until its own are drawn."""
import rig, bodies, heads, held, monsters

PARTS, BORROW = {}, {}
DEEP = {}                       # the second sheet: sets/deep.py fills it, bake.py --deep draws it
MAN, WOMAN, GOB = rig.MAN, rig.WOMAN, rig.GOBLIN


def body(name, fn, slim=True):
    PARTS['body_' + name] = (fn, MAN, {})
    if slim:
        PARTS['body_%s_slim' % name] = (fn, WOMAN, {})


def head(name, style):
    b = WOMAN if style.woman else MAN
    PARTS['head_' + name] = (lambda p, s: heads.draw(p, s, style), b, dict(snap=True, face=style))
    if hasattr(style, 'behind'):
        PARTS['hair_' + name] = (lambda p, s: None if s.back else heads.draw_behind(p, s, style), b, dict(snap=True))


def weapon(name):
    for suffix, b, d in (('', MAN, held.draw), ('_slim', WOMAN, held.draw), ('_gob', GOB, monsters.held_by_goblin)):
        if suffix == '_gob' and name in ('sabre', 'crossbow', 'wand', 'wraps', 'flask', 'standard'):
            continue                                                                       # no goblin carries these
        PARTS['main_%s%s' % (name, suffix)] = (lambda p, s, d=d: d(p, s, name), b, dict(snap=name != 'crossbow', weapon=True))      # a crossbow follows both hands, so no two frames are alike


def monster(name, fn, build=GOB, **opt):
    """name is the whole part name: body_goblin_robe, head_goblin_cap."""
    PARTS[name] = (fn, build, opt)


body('coat', bodies.coat)
body('robe', bodies.robe)
head('spiky', heads.Spiky)
head('long', heads.Long)
monster('body_goblin', monsters.raider)
monster('head_goblin', monsters.head, snap=True)

# The wardrobe. Every file in sets/ defines register(cast) and adds its own parts with body(), head(), monster(), or PARTS directly;
# weapons and shields go into held.WEAPONS and held.SHIELDS.
import importlib, pkgutil, sets, sys                                                       # noqa: E402
for m in sorted(x.name for x in pkgutil.iter_modules(sets.__path__)):
    importlib.import_module('sets.' + m).register(sys.modules[__name__])
for k in [w for w in held.WEAPONS if w not in ('banner', 'pot')]:
    weapon(k)
for k in ('banner', 'pot'):                                    # nobody in the squad carries these
    PARTS['main_%s_gob' % k] = (lambda p, s, k=k: monsters.held_by_goblin(p, s, k), GOB, dict(snap=True, weapon=True))
for k in held.SHIELDS:
    for suffix, b in (('', MAN), ('_slim', WOMAN)):
        PARTS['off_%s%s' % (k, suffix)] = (lambda p, s, k=k: held.shield(p, s, k), b, dict(snap=True, off=True))

# Still to draw. Each line goes away when the real thing is registered above.
for k, v in dict(tunic='coat', apron='coat', vest='coat', mail='coat', plate='coat', rags='coat', dress='robe', leather='coat').items():
    if 'body_' + k not in PARTS:
        BORROW['body_' + k] = 'body_' + v; BORROW['body_%s_slim' % k] = 'body_%s_slim' % v
for k in ('crop', 'bald', 'hood', 'curly', 'topknot', 'undercut', 'beard', 'bandana', 'helm', 'pony', 'bun', 'bob', 'braid'):
    if 'head_' + k not in PARTS:
        v = 'long' if k in ('pony', 'bun', 'bob', 'braid') else 'spiky'
        BORROW['head_' + k] = 'head_' + v; BORROW['hair_' + k] = 'hair_' + v
for k in ('leather', 'robe', 'raider'):
    if 'body_goblin_' + k not in PARTS:
        BORROW['body_goblin_' + k] = 'body_goblin'
for k in ('cap', 'skull', 'raider'):
    if 'head_goblin_' + k not in PARTS:
        BORROW['head_goblin_' + k] = 'head_goblin'
for k in ('greatsword', 'knife', 'spear', 'fork', 'axe', 'pick', 'hammer', 'bow', 'crook', 'stub', 'club'):
    if k not in held.WEAPONS:
        for x in ('', '_slim', '_gob'):
            BORROW['main_' + k + x] = 'main_' + ('cleaver' if x == '_gob' else 'staff' if k in ('spear', 'fork', 'crook') else 'sword') + x

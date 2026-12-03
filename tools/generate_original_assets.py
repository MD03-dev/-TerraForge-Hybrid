#!/usr/bin/env python3
"""Generate TerraForge's original pixel-art atlases. No third-party game assets are used."""
from PIL import Image, ImageDraw
from pathlib import Path
import random

ROOT = Path(__file__).resolve().parents[1] / "assets"
ROOT.mkdir(parents=True, exist_ok=True)
RNG = random.Random(420612)

def rgb(hex_color):
    h = hex_color.lstrip('#')
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def noise_tile(base, amplitude=12, size=32):
    im = Image.new('RGBA', (size, size), (*base, 255))
    px = im.load()
    for y in range(size):
        for x in range(size):
            n = RNG.randint(-amplitude, amplitude)
            px[x, y] = (max(0,min(255,base[0]+n)), max(0,min(255,base[1]+n)), max(0,min(255,base[2]+n)), 255)
    return im

def tile_atlas():
    atlas = Image.new('RGBA',(256,64),(0,0,0,0))
    palettes = [
        '#518e48','#61934c','#315e3e','#3f8ca0','#174b75','#c5a46b','#626971','#c9d9df',
        '#342f32','#59634b','#78944b','#353b46','#c6b27b','#a66a3e','#463b32','#35485e'
    ]
    for i, col in enumerate(palettes):
        base=rgb(col); im=noise_tile(base, 9 if i not in (3,4,7,8) else 6)
        d=ImageDraw.Draw(im)
        # Fine, low-contrast ground grain.
        for _ in range(34):
            x,y=RNG.randrange(2,30),RNG.randrange(2,30)
            if i in (3,4):
                c=RNG.choice(['#72b9c4','#286b91','#7fcbd0','#225a84'])
                d.line((x,y,x+RNG.randrange(2,7),y),fill=rgb(c),width=1)
            elif i in (5,12):
                c=RNG.choice(['#e0c48b','#96764a','#f0dba5','#ab8a5b'])
                d.point((x,y),fill=rgb(c))
            else:
                c=RNG.choice(['#294e32','#75a85a','#2e6339','#9bb36c'])
                if i in (6,11,14): c=RNG.choice(['#222a33','#737d83','#4b515a'])
                if i==15: c=RNG.choice(['#7aa9ba','#7d80bc','#b4c8e4','#24334c'])
                d.point((x,y),fill=rgb(c))
        if i==0: # meadow grass
            for x,y in [(5,8),(13,23),(25,13),(20,5),(8,28)]:
                d.line((x,y,x-1,y-4),fill=rgb('#a5c76c'))
                d.line((x,y,x+2,y-3),fill=rgb('#77ad55'))
        elif i==1: # flower meadow
            for x,y in [(6,8),(15,17),(25,10),(9,25),(27,27),(19,5)]:
                d.line((x,y+3,x,y),fill=rgb('#347342'))
                d.point((x,y-1),fill=rgb(RNG.choice(['#f4d56e','#e9a9c2','#f0eff0'])))
        elif i==2: # forest floor + leaf litter
            for x,y in [(6,8),(22,6),(13,22),(27,25)]:
                d.ellipse((x-2,y-1,x+2,y+1),fill=rgb('#5c9a58'))
                d.point((x,y),fill=rgb('#b0ba69'))
        elif i in (3,4): # layered water ripples
            for y in (6,15,25):
                x=RNG.randrange(1,20)
                d.line((x,y,x+RNG.randrange(5,12),y),fill=rgb('#8bd0cf' if i==3 else '#3b79a1'),width=1)
        elif i==5 or i==12: # sand and beach
            for x,y in [(4,6),(12,13),(23,8),(8,25),(28,23)]:
                d.point((x,y),fill=rgb('#ead69b'))
                d.point((x+1,y),fill=rgb('#8f7754'))
        elif i==6: # mountain rock shards
            d.polygon([(4,28),(14,6),(22,28)],fill=rgb('#737c83'))
            d.polygon([(14,6),(19,19),(12,16)],fill=rgb('#a6afb3'))
            d.polygon([(22,28),(27,15),(31,28)],fill=rgb('#4d5660'))
            d.line((14,6,19,19),fill=rgb('#d1d7d4'))
        elif i==7: # snow peaks
            d.polygon([(3,27),(14,5),(25,27)],fill=rgb('#7d939d'))
            d.polygon([(14,5),(20,17),(15,15),(10,16)],fill=rgb('#f4fbff'))
            d.polygon([(18,27),(26,13),(31,27)],fill=rgb('#94a9b1'))
            d.point((4,5),fill=rgb('#ffffff'))
        elif i==8: # lava cracks
            d.line((3,4,8,10,5,17,13,22,10,30),fill=rgb('#f0a13a'),width=2)
            d.line((22,1,19,9,25,15,21,22,29,29),fill=rgb('#ff6b27'),width=2)
            d.line((8,10,14,8),fill=rgb('#ffd25e'))
        elif i==9: # swamp pool
            d.ellipse((6,11,24,24),fill=rgb('#304d3d'))
            d.ellipse((9,13,19,18),fill=rgb('#7c9b66'))
            d.point((23,7),fill=rgb('#bbc16c'))
        elif i==10: # rich soil rows
            for y in (7,15,23,29):
                d.line((3,y,28,y),fill=rgb('#55723e'),width=2)
            for x,y in [(7,5),(19,12),(11,20),(24,26)]:
                d.line((x,y,x+1,y-3),fill=rgb('#a3c16b'))
        elif i==11: # dark rock / ore
            for x,y in [(6,9),(23,7),(13,24),(27,26)]:
                d.polygon([(x-3,y),(x,y-3),(x+3,y),(x+1,y+3)],fill=rgb('#7a8289'))
                d.point((x,y-1),fill=rgb('#b3bac0'))
        elif i==13: # autumn leaves
            for x,y in [(4,8),(15,11),(24,6),(9,24),(25,25)]:
                d.ellipse((x-2,y-2,x+2,y+2),fill=rgb(RNG.choice(['#d89a42','#bc5632','#e3bf5b'])))
        elif i==14: # charred earth
            for x,y in [(6,8),(15,23),(27,12),(20,5)]:
                d.line((x-3,y+2,x+2,y-2),fill=rgb('#8c5a3b'))
                d.point((x,y),fill=rgb('#b57a4c'))
        elif i==15: # crystal seams
            for x,y in [(7,22),(21,12),(27,25)]:
                d.polygon([(x-3,y+4),(x-1,y-5),(x+2,y-8),(x+4,y+4)],fill=rgb('#7186bd'))
                d.line((x+2,y-7,x+2,y+2),fill=rgb('#d2f3ff'))
        atlas.alpha_composite(im,(i%8*32,i//8*32))
    atlas.save(ROOT/'terrain_atlas.png')

def decoration_atlas():
    atlas=Image.new('RGBA',(256,64),(0,0,0,0))
    for i in range(16):
        im=Image.new('RGBA',(32,32),(0,0,0,0)); d=ImageDraw.Draw(im)
        # Shared small ground shadow.
        d.ellipse((5,25,27,30),fill=(15,28,24,115))
        if i in (0,1,2,3,4,5):
            trunk=rgb(['#754a31','#62442f','#725035','#805539','#5f4535','#6d4b32'][i])
            d.rectangle((14,17,18,27),fill=trunk)
            leaves=['#2f7540','#3e8b48','#286747','#a66a3e','#4d8b4b','#467c38'][i]
            d.ellipse((5,5,26,23),fill=rgb(leaves),outline=rgb('#244a32'))
            d.ellipse((9,2,23,18),fill=rgb(leaves))
            d.ellipse((9,7,15,13),fill=rgb('#79b85c' if i!=3 else '#d2a15b'))
            d.rectangle((15,19,16,26),fill=rgb('#a9784a'))
        elif i==6: # flower cluster
            for x,y,c in [(8,19,'#e8d477'),(17,14,'#e99eb6'),(24,21,'#e9e6d8')]:
                d.line((x,y+5,x,y),fill=rgb('#397347'))
                d.ellipse((x-2,y-2,x+2,y+2),fill=rgb(c),outline=rgb('#a7855a'))
        elif i==7: # crystal
            d.polygon([(7,27),(12,8),(16,2),(21,27)],fill=rgb('#688fc0'),outline=rgb('#26395d'))
            d.polygon([(16,2),(18,27),(21,27)],fill=rgb('#b6e8ee'))
            d.line((16,4,13,23),fill=rgb('#e3ffff'))
        elif i==8: # mushroom
            d.rectangle((14,17,18,28),fill=rgb('#e2d1b0'))
            d.ellipse((7,7,25,20),fill=rgb('#bd5d4b'),outline=rgb('#693b36'))
            d.ellipse((11,10,14,13),fill=rgb('#f5dfb1'))
        elif i==9: # boulder
            d.polygon([(4,26),(7,13),(14,7),(23,10),(28,24),(22,28)],fill=rgb('#69727b'),outline=rgb('#343c45'))
            d.line((8,14,14,9,20,11),fill=rgb('#a8b0b5'))
        elif i==10: # bones
            d.line((7,22,24,9),fill=rgb('#e2ddc9'),width=4)
            for x,y in [(6,21),(9,24),(22,7),(25,10)]: d.ellipse((x-2,y-2,x+2,y+2),fill=rgb('#e8e2d0'))
        elif i==11: # cactus
            d.rectangle((13,8,19,28),fill=rgb('#477d4b'),outline=rgb('#244b35'))
            d.rectangle((7,16,13,20),fill=rgb('#568c4f')); d.rectangle((7,13,10,19),fill=rgb('#568c4f'))
            d.rectangle((19,12,25,17),fill=rgb('#568c4f')); d.rectangle((22,9,25,17),fill=rgb('#568c4f'))
            for y in (12,18,24): d.point((15,y),fill=rgb('#c2cf80'))
        elif i==12: # stump
            d.rectangle((9,17,23,28),fill=rgb('#805739'),outline=rgb('#47372e'))
            d.ellipse((9,12,23,20),fill=rgb('#bc8a57'),outline=rgb('#59402d'))
            d.ellipse((13,14,19,18),outline=rgb('#88613c'))
        elif i==13: # rune stone
            d.polygon([(8,28),(10,5),(21,3),(25,27)],fill=rgb('#596b72'),outline=rgb('#293d49'))
            d.line((16,8,16,22),fill=rgb('#80d9dc'),width=2); d.line((12,14,20,14),fill=rgb('#80d9dc'),width=2)
        elif i==14: # ice spike
            d.polygon([(7,27),(11,9),(15,17),(20,3),(25,27)],fill=rgb('#a6d4e3'),outline=rgb('#597d9a'))
            d.line((20,4,20,24),fill=rgb('#f0fdff'))
        else: # reed / grass clump
            for x in (8,12,17,22,25):
                d.line((16,28,x,7+RNG.randrange(0,8)),fill=rgb(RNG.choice(['#7ba65a','#a6bd67','#527c4a'])),width=2)
        atlas.alpha_composite(im,(i%8*32,i//8*32))
    atlas.save(ROOT/'decoration_atlas.png')

def unit_atlas():
    atlas=Image.new('RGBA',(256,64),(0,0,0,0))
    # Species palette: body, cloth/armor, skin/face, outline.
    palettes=[
        ('#325f9b','#b9c8df','#d8ad86','#1c2a43'),
        ('#477b49','#8c483b','#b1c777','#203929'),
        ('#3d875f','#b2d8a5','#ead7b4','#1b4339'),
        ('#76523a','#b78c49','#d6b48a','#372b26'),
        ('#8d9295','#4c5264','#e0dbca','#363b46'),
        ('#574b9b','#382f68','#d7b98e','#27233e'),
        ('#9a744b','#8f9b65','#c49a6c','#41352a'),
        ('#7a8791','#4c5968','#b7c2c3','#343e49'),
        ('#427d77','#6f8d74','#92b4a6','#253f42'),
        ('#9b4b37','#5c3d44','#d98c55','#402a36'),
        ('#69747c','#44515d','#9ed4c8','#2d3842'),
        ('#5b9bbd','#e0c17d','#d7e9f0','#294454')]
    for i,(body,cloth,skin,outline) in enumerate(palettes):
        im=Image.new('RGBA',(32,32),(0,0,0,0)); d=ImageDraw.Draw(im)
        b,c,f,o=map(rgb,(body,cloth,skin,outline))
        d.ellipse((5,26,27,30),fill=(12,20,23,125))
        if i==6: # deer
            d.ellipse((5,11,23,22),fill=b,outline=o)
            d.rectangle((8,19,10,28),fill=o); d.rectangle((18,19,20,28),fill=o)
            d.ellipse((20,7,28,15),fill=b,outline=o); d.rectangle((25,10,29,12),fill=f)
            d.line((23,7,21,2),fill=o,width=2); d.line((25,7,27,2),fill=o,width=2)
            d.point((26,9),fill=(20,22,21,255))
        elif i==7: # wolf
            d.ellipse((5,12,25,22),fill=b,outline=o)
            d.polygon([(20,11),(22,3),(25,11)],fill=b,outline=o); d.polygon([(25,11),(29,5),(29,14)],fill=b,outline=o)
            d.ellipse((22,10,30,17),fill=b,outline=o); d.rectangle((8,19,10,28),fill=o); d.rectangle((19,19,21,28),fill=o)
            d.line((5,14,1,10,4,18),fill=o,width=2); d.point((27,13),fill=(255,225,160,255))
        elif i==9: # dragon
            d.polygon([(8,14),(2,7),(4,18),(1,23),(11,20)],fill=b,outline=o)
            d.ellipse((7,12,24,24),fill=b,outline=o)
            d.polygon([(12,14),(7,2),(17,8),(20,2),(22,14)],fill=c,outline=o)
            d.ellipse((21,7,30,15),fill=b,outline=o); d.polygon([(24,7),(25,2),(28,8)],fill=c)
            d.rectangle((11,21,13,28),fill=o); d.rectangle((20,21,22,28),fill=o)
            d.point((27,10),fill=(255,220,80,255))
        else:
            # Character silhouette with feet, torso, head and species-specific accessories.
            d.rectangle((9,22,13,29),fill=o); d.rectangle((19,22,23,29),fill=o)
            d.rectangle((7,13,25,24),fill=o)
            d.rectangle((9,14,23,22),fill=b)
            d.rectangle((10,17,22,23),fill=c)
            d.rectangle((9,6,23,15),fill=o)
            d.rectangle((11,7,21,14),fill=f)
            d.rectangle((11,15,21,17),fill=skin if i in (0,1,2,3,5) else f)
            d.point((14,11),fill=(17,22,26,255)); d.point((19,11),fill=(17,22,26,255))
            d.line((8,16,5,24),fill=o,width=3); d.line((24,16,27,23),fill=o,width=3)
            if i==0: # human helmet/hair
                d.rectangle((10,5,22,8),fill=rgb('#513c31')); d.rectangle((12,3,20,5),fill=rgb('#6a5138'))
                d.rectangle((14,18,18,20),fill=rgb('#e6d27a'))
            elif i==1: # orc tusks
                d.rectangle((10,5,22,8),fill=rgb('#293d2b')); d.point((12,15),fill=rgb('#f1e6c5')); d.point((21,15),fill=rgb('#f1e6c5'))
            elif i==2: # elf ears
                d.polygon([(10,9),(3,4),(8,13)],fill=f); d.polygon([(22,9),(29,4),(24,13)],fill=f)
                d.line((13,6,17,2),fill=rgb('#b5dc9d'),width=2)
            elif i==3: # dwarf beard
                d.polygon([(11,13),(21,13),(19,22),(13,22)],fill=rgb('#c78c4e'))
                d.rectangle((10,6,22,9),fill=rgb('#5a4936'))
            elif i==4: # skull
                d.rectangle((12,8,20,14),fill=rgb('#e4dfcf')); d.point((14,11),fill=o); d.point((19,11),fill=o)
            elif i==5: # mage hat and staff
                d.polygon([(8,7),(16,0),(23,7)],fill=c,outline=o); d.line((27,10,27,28),fill=rgb('#8d6943'),width=2); d.point((27,7),fill=rgb('#93c9ed'))
            elif i==8: # troll shoulders
                d.rectangle((4,13,27,19),fill=b,outline=o); d.rectangle((12,4,20,7),fill=rgb('#668f7f'))
            elif i==10: # golem runes
                d.rectangle((12,9,14,11),fill=rgb('#7fd8e4')); d.rectangle((19,9,21,11),fill=rgb('#7fd8e4')); d.line((16,15,16,19),fill=rgb('#7fd8e4'),width=2)
            elif i==11: # bird
                d.polygon([(8,16),(1,9),(4,21),(14,21)],fill=c,outline=o); d.polygon([(22,11),(30,14),(22,17)],fill=rgb('#e5a85d'))
        atlas.alpha_composite(im,(i%8*32,i//8*32))
    atlas.save(ROOT/'unit_atlas.png')

def building_atlas():
    atlas=Image.new('RGBA',(192,144),(0,0,0,0))
    for i in range(12):
        im=Image.new('RGBA',(48,48),(0,0,0,0)); d=ImageDraw.Draw(im)
        d.ellipse((4,39,44,46),fill=(12,18,20,110))
        wood=rgb('#80583b'); dark=rgb('#3b3433'); roof=rgb(['#87533e','#6f9549','#56606a','#8c4b41','#526e83','#7e6a9d','#b28e4d','#65544a','#9b8847','#4c8790','#956b40','#716d72'][i])
        if i==0: # cottage
            d.rectangle((8,19,40,40),fill=rgb('#9a7049'),outline=dark)
            d.polygon([(5,21),(24,5),(43,21)],fill=roof,outline=dark)
            d.rectangle((20,28,27,40),fill=dark); d.rectangle((11,25,17,31),fill=rgb('#f0cf82'))
        elif i==1: # farm
            d.rectangle((5,27,43,39),fill=rgb('#6a6338'),outline=dark)
            for x in (10,18,26,34): d.line((x,27,x+3,39),fill=rgb('#b9a85c'),width=2)
            d.rectangle((14,12,34,25),fill=rgb('#9a7549'),outline=dark); d.polygon([(12,15),(24,5),(36,15)],fill=roof,outline=dark)
        elif i==2: # lumber yard
            d.rectangle((7,25,40,39),fill=rgb('#77715c'),outline=dark)
            for y in (27,32,36): d.line((8,y,30,y),fill=rgb('#bb8a53'),width=3)
            d.rectangle((32,19,38,40),fill=wood); d.line((34,18,34,9),fill=rgb('#b0bd85'),width=2)
        elif i==3: # barracks
            d.rectangle((5,20,43,40),fill=rgb('#8a684d'),outline=dark)
            d.polygon([(3,22),(24,6),(45,22)],fill=roof,outline=dark)
            d.rectangle((19,27,28,40),fill=dark); d.rectangle((9,25,15,31),fill=rgb('#d2bb85'))
        elif i==4: # watch tower
            d.rectangle((12,12,36,41),fill=rgb('#687b8b'),outline=dark)
            d.polygon([(9,14),(24,3),(39,14)],fill=roof,outline=dark)
            d.rectangle((18,21,30,29),fill=rgb('#263e50')); d.rectangle((21,31,27,41),fill=dark)
        elif i==5: # castle
            d.rectangle((7,18,41,40),fill=rgb('#aaa18b'),outline=dark)
            d.rectangle((5,9,14,41),fill=rgb('#c0b8a1'),outline=dark); d.rectangle((34,9,43,41),fill=rgb('#c0b8a1'),outline=dark)
            for x in (5,12,34,41): d.rectangle((x,5,x+4,13),fill=roof)
            d.polygon([(16,19),(24,9),(32,19)],fill=roof); d.rectangle((19,28,29,40),fill=dark)
        elif i==6: # temple
            d.rectangle((6,23,42,40),fill=rgb('#c4b98d'),outline=dark)
            for x in (10,19,28,37): d.rectangle((x,14,x+4,39),fill=rgb('#e2d7ae'),outline=dark)
            d.polygon([(4,16),(24,3),(44,16)],fill=roof,outline=dark)
        elif i==7: # mine
            d.polygon([(5,40),(9,15),(23,5),(42,18),(44,40)],fill=rgb('#59636a'),outline=dark)
            d.ellipse((14,17,35,39),fill=rgb('#202a32')); d.line((11,18,25,9,39,18),fill=rgb('#9ba7a4'),width=2)
            d.line((17,25,31,25),fill=rgb('#b88b4c'),width=2)
        elif i==8: # windmill
            d.rectangle((18,19,32,41),fill=rgb('#e0d1ae'),outline=dark)
            d.polygon([(14,21),(25,7),(36,21)],fill=roof,outline=dark)
            d.ellipse((22,14,28,20),fill=rgb('#aa8c56'))
            for a,b in [((25,16),(8,5)),((25,16),(42,5)),((25,16),(8,34)),((25,16),(42,34))]: d.line((a[0],a[1],b[0],b[1]),fill=rgb('#d8d6c3'),width=3)
        elif i==9: # dock
            d.rectangle((6,29,42,39),fill=rgb('#9b794e'),outline=dark)
            for x in (10,21,32,40): d.rectangle((x,24,x+3,42),fill=wood)
            d.line((5,43,44,43),fill=rgb('#4e9db4'),width=2)
        elif i==10: # market
            d.rectangle((7,21,41,40),fill=rgb('#97734a'),outline=dark)
            d.polygon([(4,23),(24,8),(44,23)],fill=roof,outline=dark)
            d.rectangle((11,28,37,33),fill=rgb('#dfc78c'))
            for x in (14,23,32): d.rectangle((x,28,x+3,33),fill=rgb('#a85c42'))
        else: # ruins
            d.rectangle((6,28,42,40),fill=rgb('#777c7b'),outline=dark)
            d.rectangle((8,15,16,40),fill=rgb('#98998f'),outline=dark); d.rectangle((31,8,39,40),fill=rgb('#8f928a'),outline=dark)
            d.line((8,14,18,18),fill=rgb('#c0bdae'),width=3)
            d.ellipse((20,28,28,35),fill=dark)
        atlas.alpha_composite(im,(i%4*48,i//4*48))
    atlas.save(ROOT/'building_atlas.png')

def effects_atlas():
    atlas=Image.new('RGBA',(128,128),(0,0,0,0))
    for frame in range(4):
        # Fire: each frame changes silhouette/height.
        im=Image.new('RGBA',(32,32),(0,0,0,0)); d=ImageDraw.Draw(im)
        h=[20,24,22,26][frame]
        d.polygon([(5,29),(7,21),(11,16),(12,6+frame),(18,16),(22,9),(26,20),(28,29)],fill=rgb('#c94a25'))
        d.polygon([(9,29),(12,21),(15,15),(18,20),(22,14),(25,29)],fill=rgb('#f29b36'))
        d.polygon([(14,29),(15,22),(18,18),(21,24),(20,29)],fill=rgb('#ffe278'))
        atlas.alpha_composite(im,(frame*32,0))
        # Smoke puffs move upward and expand.
        im=Image.new('RGBA',(32,32),(0,0,0,0)); d=ImageDraw.Draw(im)
        y=17-frame*2; r=5+frame
        d.ellipse((15-r,y-r,15+r,y+r),fill=(105,119,123,170-frame*22))
        d.ellipse((8,y+4,18,y+14),fill=(135,145,145,145-frame*20))
        atlas.alpha_composite(im,(frame*32,32))
        # Impact burst.
        im=Image.new('RGBA',(32,32),(0,0,0,0)); d=ImageDraw.Draw(im)
        cx=cy=16; rad=5+frame*3
        for a in range(0,360,45):
            import math
            ex=cx+int(math.cos(math.radians(a))*rad); ey=cy+int(math.sin(math.radians(a))*rad)
            d.line((cx,cy,ex,ey),fill=rgb(['#fff0a1','#ffc357','#f28c36','#cf522d'][frame]),width=max(1,3-frame//2))
        d.ellipse((cx-3,cy-3,cx+3,cy+3),fill=rgb('#fff3b8'))
        atlas.alpha_composite(im,(frame*32,64))
        # Arcane ring and runic sparks.
        im=Image.new('RGBA',(32,32),(0,0,0,0)); d=ImageDraw.Draw(im)
        inset=7-frame
        d.ellipse((inset,inset,31-inset,31-inset),outline=rgb(['#86cfe8','#a58ae8','#dfb775','#73dab6'][frame]),width=2)
        for x,y in [(16,3),(28,16),(16,28),(3,16)]:
            d.line((x-2,y,x+2,y),fill=rgb('#f0e7bd'),width=1); d.line((x,y-2,x,y+2),fill=rgb('#f0e7bd'),width=1)
        atlas.alpha_composite(im,(frame*32,96))
    atlas.save(ROOT/'effects_atlas.png')

def app_icon():
    im=Image.new('RGBA',(256,256),rgb('#172c35')+(255,)); d=ImageDraw.Draw(im)
    d.rounded_rectangle((12,12,244,244),radius=34,outline=rgb('#76a899'),width=8)
    d.polygon([(37,133),(99,70),(160,79),(220,135),(151,199),(74,184)],fill=rgb('#568c53'),outline=rgb('#244f42'))
    d.polygon([(116,111),(143,123),(151,154),(128,160),(104,140)],fill=rgb('#4fa8c2'))
    d.polygon([(146,103),(177,42),(208,103)],fill=rgb('#cbdde2'),outline=rgb('#627c8a'))
    d.polygon([(177,42),(208,103),(177,92)],fill=rgb('#7e9daa'))
    for x,y in [(67,117),(99,100),(190,129)]:
        d.rectangle((x-3,y+10,x+3,y+21),fill=rgb('#705037'))
        d.ellipse((x-15,y-9,x+15,y+14),fill=rgb('#2e7849'),outline=rgb('#1e503d'))
    d.line((208,45,208,75),fill=rgb('#f2d27d'),width=5); d.line((193,60,223,60),fill=rgb('#f2d27d'),width=5)
    im.save(ROOT/'app_icon.png')

if __name__ == '__main__':
    tile_atlas(); decoration_atlas(); unit_atlas(); building_atlas(); effects_atlas(); app_icon()
    print('Generated original TerraForge pixel-art atlases in', ROOT)

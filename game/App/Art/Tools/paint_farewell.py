"""The last wick, seed and embroidered evening banner. No source images or fonts."""
from draw_room_art import Ink, mix
from random import Random

navy, weave = "182a34", "20343d"
bronze, gold, glint = "946a47", "dbab6c", "ffecb3"

cloth = Ink(168, 112)
cloth.poly([(3, 2), (163, 2), (166, 5), (163, 101), (145, 104),
            (84, 111), (22, 104), (5, 101)], "0f1d29")
cloth.poly([(5, 4), (162, 4), (160, 99), (143, 102), (84, 109),
            (24, 102), (7, 99)], navy)
# Scattered teal/lavender thread changes, concentrated at the folded seams.
rng = Random(32416)
for y in range(7, 102):
    margin = 11 if y < 98 else 22 + 9 * (y - 98)
    for x in range(margin, 167 - margin):
        if rng.randrange(15) == 0:
            cloth.dot(x, y, mix(navy, "708580", rng.uniform(.026, .094)))
for x in (9, 158):
    cloth.line(x, 4, x, 97, weave, 2)
    for y in range(11, 96, 5):
        cloth.line(x + 1, y, x + 1, y + 2, "6b6759")
for side in (-1, 1):
    def p(x, y): return (84 + x * side, y)
    cloth.path([p(76, 98), p(58, 101), p(0, 107)], bronze)
    cloth.path([p(78, 95), p(61, 98), p(0, 104)], "5a665d")
    cloth.line(*p(76, 8), *p(59, 8), bronze)
cloth.box(3, 2, 161, 3, "4c4840")
cloth.box(4, 1, 160, 1, gold)
for x in [1, 163]:
    cloth.box(x, 0, 4, 6, bronze)
    cloth.box(x + 1, 0, 2, 2, glint)
cloth.write("farewell_cloth")

# A woven moth with a lantern for a heart, framed by two tarn-willow branches.
blazon = Ink(138, 34)
for direction in (-1, 1):
    def p(x, y): return (68 + direction * x, y)
    def polygon(points, color): blazon.poly([p(x,y) for x,y in points], color)
    def line(points, color): blazon.path([p(x,y) for x,y in points], color)
    wing = [(2,20), (7,10), (18,6), (30,2), (28,10), (22,15), (13,19)]
    polygon(wing, bronze)
    polygon([(4,18),(9,12),(26,5),(21,12),(12,17)],gold)
    line([(5,18),(14,14),(22,9)],glint)
    polygon([(4,20),(14,18),(21,16),(17,21),(9,25),(4,25)],"826d54")
    line([(6,23),(13,20),(17,18)],"d5aa72")
    line([(5,28),(14,29),(30,25),(44,17),(62,13)],bronze)
    for x,y in [(21,27),(32,24),(42,19),(52,15)]:
        polygon([(x,y),(x+1,y-5),(x+4,y-7),(x+3,y-2)], "86a093")
        polygon([(x+2,y),(x+6,y+2),(x+11,y+1),(x+6,y+3)],"527872")
    for x,y in [(36,8),(56,5),(63,21)]:
        blazon.dot(*p(x,y),gold)
for y,r,c in [(7,1,gold),(11,2,"fce3a4"),(15,3,gold),(20,4,bronze),(23,3,gold),(26,1,gold)]:
    blazon.el(68,y,r,2,c)
blazon.poly([(68,12),(70,18),(68,22),(66,18)],glint)
blazon.write("farewell_blazon")

wick = Ink(11, 17)
wick.poly([(6,0),(7,6),(9,9),(8,12),(5,16),(3,13),(2,10),(4,6)],"bd8753")
wick.poly([(6,3),(6,7),(8,10),(5,14),(3,11),(4,9)],"ffd789")
wick.poly([(6,7),(7,10),(5,13),(4,11)],"fff3bc")
wick.write("farewell_wick")
seed = Ink(9, 9)
seed.path([(1,8),(3,6),(4,4),(5,2)],"bd8753")
seed.poly([(4,5),(4,2),(7,0),(6,3)],"ffe4a3")
seed.dot(4,3,"fff6cd")
seed.write("farewell_seed")

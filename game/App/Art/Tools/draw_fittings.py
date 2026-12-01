"""Loom Rush's inventory cels, instrument casing and shop window ironwork."""
import math
import random

from draw_room_art import Ink

OUTLINE = "141e27"
SHADE = "27323a"
IRON = "455557"
TIN = "82928b"
BRONZE = "a77654"
BRASS = "ddae70"
CREAM = "fff0bb"
GREEN = "46918b"
GLASS = "92d6b7"
EMBER = "e78351"
PURPLE = "aa8cab"


def outlined(p, points, fill):
    p.poly(points, fill)
    p.path(points + [points[0]], OUTLINE)


def coil(p, x, y, count, color):
    for i in range(count):
        line = [(x+3,y+i*3),(x+12,y-2+i*3),(x+14,y+i*3),(x+4,y+3+i*3),(x+2,y+2+i*3)]
        p.path(line,OUTLINE,3)
        p.path(line,color)
        p.line(x+5,y+i*3,x+10,y-1+i*3,CREAM)


def make_fitting(name):
    p = Ink(36, 36)
    if name == "silkSpring":
        outlined(p,[(8,9),(19,4),(28,7),(28,10),(16,16),(8,13)],TIN)
        outlined(p,[(6,24),(20,19),(29,22),(28,27),(14,32),(6,29)],IRON)
        coil(p,9,12,5,BRASS)
        p.path([(8,25),(15,28),(25,24)],TIN)
    elif name == "blastSole":
        outlined(p,[(8,7),(21,5),(22,14),(29,17),(33,20),(31,26),(8,30),(3,26),(5,22),(9,20)],IRON)
        outlined(p,[(9,8),(19,7),(19,17),(11,20),(8,18)],GREEN)
        p.path([(5,25),(12,26),(31,21)],BRASS,2)
        for x,y in [(12,13),(14,16),(23,20)]:p.box(x,y,3,1,CREAM)
    elif name == "arcSpool":
        for x,y in [(8,25),(17,7)]:
            outlined(p,[(x-4,y+1),(x+5,y-3),(x+12,y),(x+9,y+5),(x-3,y+5)],TIN)
        for i in range(5):
            p.path([(10+i*2,24-i*3),(16+i*2,27-i*3),(22+i*2,23-i*3)],BRONZE,3)
            p.line(11+i*2,24-i*3,16+i*2,26-i*3,BRASS)
        p.path([(3,15),(8,12),(6,18),(12,16)],GLASS)
    elif name == "satellite":
        p.arc(18,18,15,7,193,510,BRONZE,2)
        p.el(17,18,8,8,OUTLINE);p.el(17,17,6,6,GREEN);p.el(15,15,2,2,CREAM)
        p.arc(17,18,5,5,10,155,GLASS)
        for x,y in [(4,19),(28,12),(29,23)]:
            p.el(x,y,3,3,OUTLINE);p.el(x,y,2,2,BRASS);p.dot(x-1,y-1,CREAM)
    elif name == "forkedWick":
        for dx,dy in [(0,0),(5,4),(-2,-5)]:
            p.line(10,25,24+dx,8+dy,OUTLINE,3);p.line(11,25,25+dx,8+dy,TIN)
            p.line(20+dx,13+dy,25+dx,8+dy,CREAM)
        outlined(p,[(5,25),(10,20),(16,24),(14,29),(9,32),(4,29)],BRONZE)
        p.line(7,25,12,28,BRASS)
    elif name == "glasswing":
        outlined(p,[(5,30),(8,17),(16,10),(31,3),(28,17),(22,22),(13,24)],GREEN)
        p.path([(6,28),(15,19),(29,5)],CREAM)
        p.path([(12,20),(13,14),(24,9)],GLASS);p.path([(16,18),(23,17),(26,12)],GLASS)
        p.path([(6,31),(12,25),(16,25)],BRASS,2)
    elif name == "sapMagnet":
        outlined(p,[(5,8),(12,7),(15,21),(20,24),(25,20),(23,9),(29,6),(32,20),(28,28),(19,32),(11,28),(8,23)],GREEN)
        p.path([(9,15),(13,23),(18,27),(22,27)],GLASS)
        for x,y in [(5,8),(23,9)]:p.poly([(x,y),(x+6,y-2),(x+7,y+5),(x+1,y+7)],BRASS)
        p.el(19,12,2,2,CREAM)
    elif name == "overclock":
        outlined(p,[(9,7),(18,4),(25,8),(26,17),(22,23),(17,26),(10,21),(7,14)],GREEN)
        p.path([(11,17),(11,10),(17,7)],GLASS)
        p.path([(14,19),(14,13),(17,16),(20,10),(20,19)],CREAM,2)
        outlined(p,[(12,22),(22,20),(23,26),(17,31),(12,28)],BRONZE)
        p.path([(13,25),(20,23)],BRASS)
    elif name == "ward":
        outlined(p,[(4,8),(17,3),(31,9),(29,20),(24,27),(17,32),(10,26),(6,19)],BRASS)
        outlined(p,[(8,11),(17,7),(27,11),(25,19),(21,25),(17,28),(12,22)],GREEN)
        p.path([(11,12),(16,11),(16,24)],GLASS);p.path([(19,22),(23,14)],TIN)
    elif name == "ricochet":
        outlined(p,[(4,22),(16,8),(29,6),(30,12),(19,15),(9,27)],TIN)
        outlined(p,[(11,28),(24,14),(32,16),(29,22),(25,22),(17,31)],GREEN)
        p.line(7,22,18,10,CREAM);p.path([(12,26),(22,16),(28,16)],BRASS)
    elif name == "thornCrown":
        outlined(p,[(3,11),(11,17),(14,5),(19,17),(28,6),(27,16),(33,14),(29,25),(13,31),(6,27)],GREEN)
        p.path([(7,25),(14,27),(28,22)],GLASS,2)
        for x,y in [(4,11),(14,5),(28,6),(32,14)]:p.dot(x,y,BRASS)
        p.el(16,23,2,2,EMBER)
    elif name == "afterburn":
        for angle in [0,72,144,216,288]:
            a=math.radians(angle)
            x,y=round(18+math.cos(a)*8),round(16+math.sin(a)*8)
            p.el(x,y,6,6,OUTLINE);p.el(x,y-1,4,5,EMBER);p.el(x-1,y-2,2,2,BRASS)
        p.el(18,16,5,5,BRONZE);p.el(17,15,3,3,CREAM)
        p.path([(19,23),(21,29),(18,32)],GREEN,2)
    elif name == "heartglass":
        outlined(p,[(3,11),(7,6),(12,6),(17,11),(23,5),(29,6),(32,12),(30,19),(18,31),(6,22)],"a84e55")
        p.poly([(6,12),(10,9),(15,12),(11,18)],"f28879")
        p.path([(21,12),(25,9),(28,10)],CREAM,2)
        p.path([(12,23),(18,28),(24,22)],BRONZE)
    elif name == "bounty":
        outlined(p,[(8,12),(13,8),(23,8),(26,12),(29,27),(24,31),(10,31),(6,27)],BRONZE)
        outlined(p,[(9,14),(24,12),(25,24),(20,28),(10,26)],GREEN)
        for x,y in [(13,21),(19,18),(21,23),(15,24)]:
            p.el(x,y,2,2,BRASS);p.dot(x,y-1,CREAM)
        p.box(10,7,14,3,OUTLINE);p.box(11,7,11,2,BRASS)
    else:
        outlined(p,[(5,27),(23,9),(27,13),(10,32)],BRASS)
        outlined(p,[(17,10),(21,4),(27,4),(32,8),(31,14),(26,18),(22,16)],EMBER)
        p.el(24,8,3,2,CREAM);p.path([(7,27),(19,15)],CREAM)
    return p


def panel():
    p=Ink(72,52)
    outer=[(0,6),(5,6),(5,2),(10,2),(10,0),(60,0),(60,2),(66,2),(66,5),(71,5),(71,44),(67,44),(67,49),(62,49),(62,51),(8,51),(8,49),(4,49),(4,45),(0,45)]
    p.poly(outer,OUTLINE)
    p.poly([(3,8),(8,8),(8,4),(63,4),(63,8),(68,8),(68,42),(63,42),(63,47),(8,47),(8,43),(3,43)],"48575a")
    p.box(5,10,62,30,"26363d");p.box(10,6,52,39,"26363d")
    p.box(11,8,50,35,"202e35");p.box(7,11,57,29,"202e35")
    p.path([(6,6),(10,3),(60,3)],TIN)
    p.path([(5,44),(9,48),(60,48)],"101d25")
    for x,y in [(5,9),(65,9),(6,42),(63,43)]:
        p.box(x,y,3,3,OUTLINE);p.box(x,y,2,2,BRONZE);p.dot(x,y,BRASS)
    p.write("works_housing")


def window():
    p=Ink(416,300)
    rim="242d34"; dim="3a4144"; trim="5e615d"
    # A curved glass transom and two cast stanchions frame the existing district paintings.
    for x in [-58,54,166,278,390]:
        p.arc(x+55,57,56,51,185,355,rim,4)
        p.arc(x+55,56,56,51,190,350,dim)
        for d in [12,32,55,80,99]:
            p.line(x+d,0,x+d,12+abs(55-d)//4,rim,2)
    for x in [6,399]:
        p.box(x,0,9,274,rim);p.box(x+2,0,2,262,dim)
        for y in range(24,273,57):
            p.box(x-2,y,14,4,OUTLINE);p.box(x-1,y,12,1,trim);p.dot(x+1,y+1,BRONZE)
    p.poly([(0,0),(102,0),(76,6),(27,12),(0,38)],OUTLINE)
    p.path([(0,34),(28,10),(78,4)],dim,2)
    p.line(351,0,407,52,rim,5);p.line(352,0,407,50,dim)
    r=random.Random(601)
    for x in range(-12,430,24):
        y=272+r.randint(-2,1)
        p.box(x,y,24,28,rim);p.box(x,y,23,2,trim);p.box(x+2,y+5,21,1,dim)
    p.box(0,285,416,15,"18232a")
    p.box(0,283,416,2,"3c4241")
    for x in range(8,412,15):
        p.box(x,286,8,2,dim);p.dot(x+2,286,BRONZE)
    # A hanging brass signal lamp is the only bright object in the foreground.
    p.path([(373,0),(373,23),(369,27)],dim,2)
    p.arc(369,32,6,6,175,360,BRONZE,2)
    p.poly([(360,35),(363,31),(374,31),(378,35),(376,37),(362,37)],IRON)
    p.box(363,37,11,12,BRASS);p.box(365,38,3,7,CREAM)
    p.line(370,37,370,48,BRONZE);p.box(361,49,16,3,rim);p.box(364,52,10,2,BRONZE)
    p.write("works_window")


if __name__=="__main__":
    names=["silkSpring","blastSole","arcSpool","satellite","forkedWick","glasswing","sapMagnet","overclock","ward","ricochet","thornCrown","afterburn","heartglass","bounty","quickmatch"]
    sheet=Ink(len(names)*36,36)
    for i,name in enumerate(names):
        cell=make_fitting(name)
        for row in range(36):
            start=row*sheet.w+i*36
            sheet.data[start:start+36]=cell.data[row*36:row*36+36]
    sheet.write("works_fittings")
    panel()
    window()

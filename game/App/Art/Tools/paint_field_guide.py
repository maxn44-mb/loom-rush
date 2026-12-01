"""Ink the lamplighter's vellum, practice ribbon, wandering light and folded training moth."""
from draw_room_art import Ink, mix


def vellum():
    p=Ink(78,72)
    p.poly([(1,5),(5,2),(36,2),(39,4),(42,2),(72,1),(76,4),(76,69),
            (42,69),(38,70),(33,68),(2,69)], "5c4337")
    p.poly([(3,5),(7,3),(33,3),(39,5),(46,3),(73,2),(74,65),(46,66),
            (38,68),(32,65),(3,66)], "c8af81")
    for x in range(5,73):
        d = min(abs(x-38), 6)/6
        p.line(x,6,x,64,mix("afa17e","e5d2a7",d))
    for y in [5, 63, 66]:
        p.path([(5,y),(32,y),(38,y+2),(46,y),(72,y-1)],"b39a72")
    for x,sign in [(6,1),(71,-1)]:
        p.path([(x,18),(x,8),(x+sign*10,8)],"917b5f")
        p.path([(x,12),(x+sign*4,8),(x+sign*7,8)],"ae8760")
        p.dot(x+sign*3,11,"866b54")
    # Wide centre-gutter artwork has its own lining. A single leaf is rendered by cropping below.
    leaf=Ink(72,72)
    for y in range(72):
        for x in range(72):
            xx = x if x<35 else 42+x-35
            leaf.dot(x,y,p.data[y*p.w+min(77,xx)])
    leaf.write("guide_vellum")


def ribbon():
    p=Ink(90,46)
    p.poly([(0,3),(8,3),(10,1),(78,1),(80,3),(89,3),(85,12),(88,20),
            (85,37),(89,42),(74,42),(71,45),(51,43),(14,43),(12,41),(1,42),(4,33),(2,19),(4,10)],"1b3037")
    p.path([(4,4),(11,4),(13,3),(77,3),(81,5),(86,5)],"757a69")
    p.path([(5,39),(13,39),(16,41),(50,41),(71,43),(75,40),(85,40)],"96856b")
    for x in range(12,79,4): p.dot(x,6,"676d60")
    p.write("guide_ribbon")


def wisp():
    p=Ink(17,16)
    for sign in [-1, 1]:
        p.poly([(8,8),(8+sign*4,3),(8+sign*7,3),(8+sign*5,7),(8+sign*2,9)],"b3bd9e")
        p.path([(8+sign*2,7),(8+sign*5,4),(8+sign*6,4)],"f4dfa9")
    p.el(8,9,2,3,"cd965e")
    p.box(7,8,3,3,"f9ce76"); p.box(8,8,1,2,"fff1bb")
    p.dot(8,14,"b0b38b"); p.dot(6,15,"82988a")
    p.write("guide_wisp")


def target():
    p=Ink(31,31)
    p.el(16,29,8,1,"263436")
    p.box(14,10,3,18,"615345")
    p.line(15,17,15,27,"ccb486")
    p.path([(10,27),(21,27),(23,29),(9,29)],"a29174")
    for sign in [-1,1]:
        def wing(points): return [(15+sign*x,y) for x,y in points]
        p.poly(wing([(1,12),(8,5),(14,4),(12,13),(8,17),(11,18),(6,23),(1,17)]),"947961")
        p.poly(wing([(1,12),(8,6),(13,5),(11,13),(6,15)]),"e5c996")
        p.poly(wing([(2,13),(12,6),(8,13)]),"9d8b74")
        p.poly(wing([(1,15),(6,15),(10,17),(5,20)]),"e1b78a")
        p.line(15+sign,12,15+sign*4,6,"c29d73")
    p.box(14,12,3,6,"6e695c"); p.dot(15,12,"fff1be")
    p.write("guide_target")


if __name__ == "__main__":
    vellum()
    ribbon()
    target()
    wisp()

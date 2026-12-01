"""Carved bay and distant hothouse drawn to the registered gouache paintings."""
import numpy as np
from PIL import Image, ImageFilter
from cel_drawing import Cel


def nave_stone(size, master):
    stone = Cel(640, 320, size)
    # The centre bay has a compound pointed arch. Two forked stone stems pick up
    # the underside of the stained rose. Their feet rest directly on the old sill.
    for side in (stone, stone.at(x=640, sx=-1)):
        bow = 'M 232 232 L 232 154 C 230 116 232 96 247 77 C 264 55 295 49 320 28'
        branch = 'M 232 214 C 232 183 243 164 268 150'
        shoulder = 'M 232 157 C 232 128 250 103 275 97'
        for curve, width in [(bow, 6.1), (branch, 4.75), (shoulder, 3.8)]:
            side.path(curve, None, '#2f3b50', width)
            side.at(x=-.38).path(curve, None, '#49505f', width*.72)
            side.at(x=-.73,y=-.32).path(curve, None, '#666967', width*.24)
        side.path('M 227 232 L 227 228 L 229 226 L 229 220 L 234 220 L 235 226 L 238 228 L 238 232 Z',
                  '#48515a','#344352',.7)
        side.path('M 228 228 L 235 228 M 229 221 L 233 221',None,'#74746c',.75)
        side.path('M 230 153 L 234 153 M 230 154 L 234 154',None,'#686b68',.65)
    stone.path('M 318 29 Q 320 26 322 29 L 321 36 L 319 36 Z','#766d62',None)
    # The colours in the stone vary with the existing brushwork and moonlight.
    pixels=np.array(stone.done(),dtype=float)
    base=np.array(master.convert('L').resize(size),dtype=float)
    y,x=np.indices(base.shape)
    grain=(np.asarray(master.convert('L').filter(ImageFilter.GaussianBlur(1.8)).resize(size),
                      dtype=float)-base)
    value=(base-71)*.21+grain*.42+1.5*np.sin(x*.062+y*.074)+1.6*np.sin(y*.025)
    pixels[:,:,:3]=np.clip(pixels[:,:,:3]+value[:,:,None],0,255)
    pixels[:,:,3]*=.90
    return Image.fromarray(np.uint8(pixels))


def grove_glasshouse(master):
    size=master.size
    house=Cel(416,300,size)
    # The original small round lodge remains at the end of the east gallery.
    # The palm house at its western end has a luminous curved roof, a lantern
    # and two low galleries of cold panes. All colours come from the far valley.
    walls='#586f7d'; iron='#476377'; light='#879894'
    house.path('M 292 181 L 292 175 L 301 168 L 321 168 L 324 174 L 324 181 Z',
               '#71858b',iron,.8)
    house.path('M 292 176 L 302 170 L 321 170 L 324 176 Z','#738890',None)
    house.path('M 292 176 L 324 176 L 324 182 L 292 182 Z',walls,None)
    house.path('M 348 166 L 360 166 L 375 174 L 375 180 L 348 182 Z','#73858a',iron,.7)
    house.path('M 348 174 L 373 174 L 373 180 L 348 182 Z',walls,None)
    # Broken, short highlights keep the distant glazing connected to the gouache.
    for x in [297,303,310,317,353,360,367]:
        house.path(f'M {x} 176 L {x} 180',None,'#96a09a',.64)
    house.path('M 317 173 Q 319 159 326 155 Q 330 152 334 148 Q 337 152 343 155 Q 351 160 353 173 Z',
               '#879895',iron,1)
    house.path('M 334 149 Q 346 159 346 172 L 353 173 Q 351 159 342 155 Z','#6f8690',None)
    house.path('M 318 172 L 353 172 L 352 181 L 319 182 Z',walls,iron,.75)
    for x in [321,327,334,341,348]:
        house.path(f'M {x} 173 L {x} 180',None,'#a0a798',.8)
    for x in [321,326,332,338,344,350]:
        control=334+(x-334)*.70
        house.path(f'M 334 149 Q {control} 154 {x} 171',None,iron,.76)
    house.path('M 320 165 Q 334 162 350 165 M 318 172 Q 335 169 352 172',None,'#4f6878',.84)
    house.path('M 330 149 L 330 146 L 334 143 L 337 146 L 337 149 Z','#879792',iron,.55)
    house.path('M 334 143 L 334 140',None,iron,.65)
    house.path('M 292 181 Q 319 178 335 181 Q 349 183 376 177 L 377 183 Q 349 182 327 184 Q 310 182 292 183 Z',
               '#506d78',None)
    overlay=house.done()
    pixels=np.asarray(overlay).copy()
    h,w=pixels.shape[:2]
    y,x=np.indices((h,w))
    # Pigment thins into the valley wash. The last row disappears into the shore.
    alpha=np.clip(.68+(179-y/(h/300))*.012,.22,.76)
    variation=np.cos(x*.055+y*.09)*1.5+np.sin(x*.14-y*.19)*.8
    pixels[:,:,:3]=np.uint8(np.clip(pixels[:,:,:3].astype(float)+variation[:,:,None],0,255))
    pixels[:,:,3]=np.uint8(pixels[:,:,3]*alpha)
    return Image.alpha_composite(master.convert('RGBA'),Image.fromarray(pixels)).convert('RGB')

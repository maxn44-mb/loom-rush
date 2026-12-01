// Ink masters for the keeper's printed marks and die-cut stationery.
// Run with Node and sharp. The four painting masters live next to this script.
const sharp = require('sharp');
const path = require('node:path');
const out = path.resolve(__dirname, '../../App/Art/RoomArt');
const ink = '#302835', honey = '#e9ae57', milk = '#f5e5bd', willow = '#8bbbaf', teal = '#244653';
const pathTag = (d, fill, stroke = 'none', w = 2) => `<path d="${d}" fill="${fill}" stroke="${stroke}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
const shape = d => pathTag(d, 'white');
const line = d => pathTag(d, 'none', 'white', 2.5);
const stamp = (area, cuts = '') => `<path fill="white" fill-rule="evenodd" d="${area} ${cuts}"/>`;
const marks = {
  moth: shape('M16 17C11 9 5 4 2 4C1 14 5 20 12 20Q6 20 5 28Q12 29 16 22Q20 29 27 26Q26 20 20 19Q30 18 30 4Q24 4 16 17Z') + line('M16 20Q15 9 11 6M16 17Q17 11 22 6'),
  leaf: stamp('M3 29C3 14 11 4 30 2C27 18 22 27 8 27Z','M6 26Q21 13 25 7Q14 14 6 26Z'),
  flame: stamp('M16 2C19 12 26 9 25 5C34 22 26 30 16 30C1 29 1 18 9 10Q7 19 12 16Q17 10 16 2Z','M17 17Q17 22 12 23Q12 30 19 27Q23 23 20 20Q18 25 17 17Z'),
  pollen: stamp('M16 1C21 6 29 11 29 17C29 23 19 30 15 31C10 26 3 22 3 16C3 10 10 6 16 1Z','M16 6C19 11 24 14 24 17C23 21 18 25 15 27C11 24 8 20 8 16C8 12 11 9 16 6Z') + shape('M16 10L19 15L22 17L18 19L15 23L13 19L10 16L14 14Z'),
  heart: stamp('M16 29Q0 19 1.5 10Q3 0 12 5Q15 6 16 10Q22 0 28 5Q37 12 25 22Z','M5 12Q5 7 10 8Q9 10 5 12Z'),
  clock: stamp('M16 2A14 14 0 1 1 15.9 2Z','M16 6A10 10 0 1 0 16.1 6Z') + line('M16 9V17L22 20'),
  book: stamp('M2 5Q10 2 16 7Q23 2 30 5V27Q22 24 16 30Q9 25 2 27Z','M5 8Q11 7 14 10V24Q9 21 5 23ZM18 10Q23 7 27 8V23Q21 21 18 24Z'),
  gear: stamp('M12 2H20L21 6L24 7L28 6L31 12L27 15V18L30 21L27 27L22 25L19 28L18 31L12 30L11 26L8 24L4 26L1 20L5 17L4 14L1 11L5 5L9 7L12 5Z','M16 10A6 6 0 1 0 16.1 10Z'),
  flag: shape('M5 30L8 3L11 2L11 5Q17 0 22 5Q26 8 30 5L27 17Q22 20 18 15Q14 12 10 16L8 30Z'),
  jump: shape('M3 17Q10 8 16 2Q21 9 30 17L26 19L19 14L18 28Q15 31 12 28L13 14L6 20Z'),
  rush: shape('M1 9Q14 11 23 8L19 3L31 14Q29 19 18 25L20 19L8 22L12 16L3 18L8 13Z'),
  spark: shape('M19 1L27 3L19 13L28 12L8 32L13 19L5 20Z'),
  shield: stamp('M16 1Q21 6 29 7Q29 23 16 31Q3 23 3 7Q12 6 16 1Z','M16 6V25Q23 20 24 11Z'),
  fork: line('M16 29L16 17Q8 12 5 5M16 18Q25 12 27 4')+shape('M3 8L3 2L9 5ZM23 4L29 1L29 8Z'),
  orbit: line('M2 24C-2 17 23 3 28 6C36 12 9 30 2 24Z')+shape('M16 10A6 6 0 1 1 15.99 10ZM27 3A3 3 0 1 1 26.99 3Z'),
  bank: line('M3 4L16 24L26 10M20 11L28 8L27 16M5 29L24 27'),
  crown: stamp('M2 7L10 14L16 2L23 13L31 6L27 26L6 27Z','M8 21L25 20L24 23L8 24Z'),
  spool: stamp('M4 4Q16 1 29 4L28 8L24 10L23 23L29 25L28 29Q16 32 4 28L4 24L8 22L9 10L4 8Z','M11 12L21 13L21 15L11 14ZM11 17L20 18L20 20L11 19Z'),
  blast: shape('M16 1L19 11L27 5L24 14L32 15L24 19L29 27L19 23L16 32L13 23L3 28L8 19L0 15L9 14L5 5L13 11Z'),
  wing: stamp('M3 29Q4 8 29 2Q31 13 22 17Q24 22 15 23Q14 28 3 29Z','M6 25Q18 10 26 6Q14 11 6 25Z'),
  arrow: shape('M1 15Q13 14 20 14L16 5Q23 10 31 16Q23 23 15 27L20 18Q10 19 1 18Z'),
  lock: stamp('M5 14H9V10C9 0 23 0 23 10V14H27L26 29L6 30Z','M12 14H20V10C20 4 12 4 12 10ZM16 17A2 2 0 1 0 16.1 17Z'),
  bell: shape('M3 24Q8 20 8 13Q8 5 14 4Q15 0 18 2Q20 3 18 4Q25 7 25 15Q25 21 30 23Q21 28 3 25ZM12 28Q17 34 21 28Z'),
  play: shape('M6 2Q16 6 29 16Q19 22 5 30Q8 17 6 2Z'),
  sound: shape('M2 12H8L18 3L17 29L8 21L2 20Z') + line('M23 10Q29 16 23 22M27 5Q36 16 27 27'),
  silent: shape('M2 12H8L18 3L17 29L8 21L2 20Z') + line('M22 12L30 20M30 12L22 20'),
  lamp: stamp('M8 11Q11 8 11 6Q11 0 17 1Q23 1 22 8L26 12L25 15L23 26L26 29L8 30L9 26L6 14Z','M14 7H19Q20 3 17 3Q13 3 14 7ZM10 15L12 25L20 25L22 15Z')+shape('M15 22Q13 19 17 16Q16 19 19 20Q19 24 15 22Z')
};
const svg = (w,h,view,content) => Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${view}">${content}</svg>`);
const put = (name,data) => sharp(data).png().toFile(path.join(out,`cel_${name}.png`));
const field = (d, f, s=ink, width=2)=>pathTag(d,f,s,width);
const goldLine = d=>pathTag(d,'none',honey,1.7);
const wing = field('M8 26Q4 10 2 9Q12 8 17 16Q19 7 31 3Q32 17 22 22Q28 22 26 28Q18 28 15 24Q11 31 6 30Z',willow);
const wisp = wing+field('M13 21Q10 16 16 12Q20 9 22 15Q22 21 17 24Z',honey)+field('M16 16L18 13L19 16L22 17L19 18L17 21L16 18L14 17Z',milk,'none');
const target = field('M13 30Q15 21 14 14L18 14L19 30Z','#a46d50')+field('M15 21Q7 21 3 13L2 4Q10 4 16 11Q20 4 30 3L28 14Q23 20 17 21Z',milk)+goldLine('M7 8L14 16M25 8L19 16')+field('M16 8L19 13L17 20L14 17Z',honey);
const clothPath='M1 4Q10 5 16 2Q45 3 61 1Q81 4 91 2L87 12L92 22Q66 22 50 24L1 22L5 13Z';
const ribbon=field(clothPath,teal,ink,1.5)+goldLine('M8 5Q32 5 50 4M66 4L84 4M8 20Q37 21 62 20M71 20L86 19');
const paper = `<defs><linearGradient id="page"><stop stop-color="#b59c7b"/><stop offset="0.04" stop-color="#ecdbb6"/><stop offset="0.13" stop-color="#f6e8c9"/><stop offset="0.90" stop-color="#ebd9b8"/><stop offset="1" stop-color="#bba585"/></linearGradient></defs>`+ field('M2 4Q24 1 52 3L92 1L94 64Q71 67 50 64Q30 67 2 65Z','url(#page)', '#9b8267',1.2)+pathTag('M6 5L6 59M85 62Q65 60 55 62M12 8Q18 7 23 8M88 9Q87 18 89 24', 'none','#cfb890',.8)+Array.from({length:180},(_,i)=>`<circle cx="${(i*63.3)%89+3}" cy="${(i*75.9)%58+5}" r=".21" fill="#8a735d" opacity=".23"/>`).join('');
const controlFaces = ['left','right','jump','rush'].map((key,i)=>{
 const swatch = i===3?honey:milk;
 let icon = i < 2 ? marks.arrow : marks[key];
 icon=icon.replaceAll('white',swatch);
 const part=`<g transform="translate(10 10) scale(1.38)${i===0?' translate(32 0) scale(-1 1)':''}">${icon}</g>`;
 const fieldColor = i===3?'#493c42':'#254653';
 const outline = field('M32 4Q47 4 59 21Q65 35 54 47Q45 59 32 61Q18 59 7 45Q0 32 8 20Q18 6 32 4Z',fieldColor,ink,3);
 return `<g transform="translate(${i*64} 0)">${outline}${pathTag('M7 28Q10 12 30 7Q44 7 53 19M53 46Q42 56 31 58M13 44L10 40','none',i===3?honey:willow,2)}${part}</g>`;
}).join('');
const windowFrame=`${field('M0 0H416V16Q319 3 262 11Q210 15 201 24Q146 1 75 9Q25 14 0 30Z',ink)}${field('M0 0Q28 10 25 55Q18 112 17 160Q11 234 38 300H0Z','#302f3a')}${field('M416 0Q387 26 395 77Q403 147 391 204Q389 248 365 300H416Z','#303842')}${goldLine('M19 43Q13 128 10 166M402 24Q393 62 404 127M5 8Q57 6 77 4')}`;
async function inkMasters(){
 await put('ui_marks',svg(64*Object.keys(marks).length,64,`0 0 ${32*Object.keys(marks).length} 32`,Object.values(marks).map((m,i)=>`<g transform="translate(${i*32} 0)">${m}</g>`).join('')));
 await Promise.all([put('control_glyphs',svg(512,128,'0 0 256 64',controlFaces)),put('guide_target',svg(128,128,'0 0 32 32',target)),put('guide_wisp',svg(96,96,'0 0 32 32',wisp)),put('guide_vellum',svg(288,204,'0 0 96 68',paper)),put('guide_ribbon',svg(282,78,'0 0 94 26',ribbon)),put('works_window',svg(832,600,'0 0 416 300',windowFrame))]);
}
async function paintAssets([title,panels,tools,binding]) {
 for(const [name,input,width] of [['loom_wordmark',title,680],['guide_home_lights',panels,780],['works_housing',binding,480]]) {
   await sharp(input).resize({width}).png({palette:true,quality:95}).toFile(path.join(out,`cel_${name}.png`));
 }
 const {width,height}=await sharp(tools).metadata();
 const size = 116;
 const cells=[];
 for(let i=0;i<15;i++) {
   const x=Math.round(i%5*width/5), y=Math.round(Math.floor(i/5)*height/3);
   const w=Math.round((i%5+1)*width/5)-x, h=Math.round((Math.floor(i/5)+1)*height/3)-y;
   const crop=await sharp(tools).extract({left:x,top:y,width:w,height:h}).resize(108,108,{fit:'contain',background:{r:0,g:0,b:0,alpha:0}}).png().toBuffer();
   cells.push({input:crop,left:i*size+4,top:4});
 }
 await sharp({create:{width:size*15,height:size,channels:4,background:{r:0,g:0,b:0,alpha:0}}}).composite(cells).png().toFile(path.join(out,'cel_works_fittings.png'));
}
async function main() {
  await inkMasters();
  const inputs = process.argv.slice(2);
  const defaults = ['wordmark', 'illuminations', 'fittings', 'binding']
    .map(name => path.join(__dirname, 'PrintMasters', `${name}.webp`));
  if (inputs.length !== 0 && inputs.length !== 4) throw new Error('Expected four master image paths.');
  await paintAssets(inputs.length ? inputs : defaults);
}
main().catch(error => { console.error(error); process.exitCode = 1; });

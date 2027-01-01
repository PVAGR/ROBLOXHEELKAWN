from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parent
sheet=Image.new('RGB',(900,1010),'#182328')
draw=ImageDraw.Draw(sheet)
font=ImageFont.truetype('segoeui.ttf',22)
draw.text((450,42),'H E E L K A W N    /    MATERIALS     +     01',font=font,anchor='mm',fill='#d6c499')
for i,path in enumerate(sorted((root/'Previews').glob('*.png'))):
    im=Image.open(path).convert('RGBA').resize((260,260),Image.Resampling.LANCZOS)
    x,y=20+300*(i%3),78+306*(i//3)
    sheet.paste(im,(x,y),im)
    draw.text((x+130,y+274),path.stem,font=font,anchor='mm',fill='#eeeade')
sheet.save(root/'Collection.png')

# 앱 아이콘: 무지개 안대로 눈을 감은 감자 (1024x1024). python3 make_icon.py
import os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__)); os.chdir(HERE)
K = '#1d1a24'; Y = '#FFD84D'
RB = ['#E8483B', '#F59A2F', '#FFD84D', '#3DBE6B', '#3E8EDE', '#8A5BD6']
L = lambda d, w=10, c=K: f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'

body = 'M-95 -60 C-110 -200 -80 -330 0 -330 C80 -330 110 -200 95 -60 C80 -10 -80 -10 -95 -60 Z'
band = ''.join(L(f'M-118 {-236 + i * 9} Q0 {-220 + i * 9} 118 {-236 + i * 9}', 9.6, c).replace('stroke-linecap="round"', 'stroke-linecap="butt"') for i, c in enumerate(RB))
potato = ('<g transform="translate(512 985) scale(2.6)">'
          + f'<path d="{body}" fill="#fff" stroke="{K}" stroke-width="9"/>'
          + f'<clipPath id="b"><path d="{body}"/></clipPath>'
          + f'<g clip-path="url(#b)">{band}' + L('M-118 -241 Q0 -225 118 -241', 5) + L('M-118 -182 Q0 -166 118 -182', 5) + '</g>'  # 안대 + 테두리
          + f'<path d="{body}" fill="none" stroke="{K}" stroke-width="9"/>'
          + f'<path d="M96 -220 Q130 -204 136 -170 Q118 -186 98 -194 Z" fill="{RB[4]}" stroke="{K}" stroke-width="5" stroke-linejoin="round"/>'
          + f'<path d="M98 -206 Q140 -210 156 -188 Q130 -192 100 -196 Z" fill="{RB[0]}" stroke="{K}" stroke-width="5" stroke-linejoin="round"/>'  # 매듭
          + f'<ellipse cx="-60" cy="-138" rx="18" ry="10" fill="#F2A7A7"/><ellipse cx="60" cy="-138" rx="18" ry="10" fill="#F2A7A7"/>'
          + L('M-14 -126 Q0 -114 14 -126', 7)  # 평온
          + '</g>')
s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><rect width="1024" height="1024" fill="{Y}"/>{potato}</svg>'
open('icon.svg', 'w').write(s)
ch = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
for name, rad in (('icon', '0'), ('icon_preview', '22.5%')):
    open('t.html', 'w').write(f'<meta charset=utf-8><style>body{{margin:0;background:#fff}}div{{width:1024px;height:1024px;border-radius:{rad};overflow:hidden}}</style><div>{s}</div>')
    subprocess.run([ch, '--headless=new', '--hide-scrollbars', '--window-size=1024,1024', f'--screenshot={HERE}/{name}.png', 'file://' + HERE + '/t.html'], capture_output=True, timeout=60)
os.remove('t.html')

"""눈을감자 1.1 앱스토어 1번 스크린샷: 소개 만화 4칸 모음 (그거망고 1.0.1 만화 스크린샷과 같은 배치).
카드 원본 SVG(~/Documents/프로불편러/카드/판도라의상자)에서 아래 'AI 재능낭비 n/10'을 빼고, 욕설 줄임말은 순하게 바꿈."""
import os, re, subprocess, sys
CARDS = os.path.expanduser('~/Documents/프로불편러/카드/판도라의상자')
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'screenshots_1.1', '1_만화.png')
TITLE = sys.argv[2] if len(sys.argv) > 2 else '문 열기 전에 폰으로 먼저 봅니다'
CH = sys.argv[1]

def card(name):
    s = open(f'{CARDS}/{name}.svg').read()
    s = re.sub(r'<text[^>]*>AI 재능낭비</text>', '', s)
    s = re.sub(r'<text[^>]*>\d+/10</text>', '', s)
    s = s.replace('우엑 ㅅㅂ..', '우엑..')
    s = re.sub(r'class="pop"', '', s)
    return s.replace('<svg ', '<svg width="607" height="759" ', 1)

panels = ''.join(f'<div class="p">{card(n)}</div>' for n in ('2_열까', '3_불편함', '4_살짝', '5_안심'))
html = f'''<meta charset=utf-8><style>
html,body{{margin:0;width:1320px;height:2868px;background:#F2EEE6;font-family:"Apple SD Gothic Neo";}}
h1{{position:absolute;top:452px;width:100%;text-align:center;margin:0;font-size:66px;font-weight:800;color:#1d1a24;letter-spacing:-1px}}
.g{{position:absolute;top:702px;left:40px;display:grid;grid-template-columns:607px 607px;gap:25px}}
.p{{width:607px;height:759px;border-radius:22px;overflow:hidden;background:#fff}}
.p svg{{display:block}}
.f{{position:absolute;top:2366px;width:100%;text-align:center;font-size:44px;color:#6d6a66}}
</style><h1>{TITLE}</h1><div class="g">{panels}</div><div class="f">@ai.nangbi</div>'''
tmp = '/private/tmp/claude-501/s/575264046171/scratchpad/comic_shot.html'
open(tmp, 'w').write(html)
subprocess.run([CH, '--headless=new', '--hide-scrollbars', '--force-device-scale-factor=1', '--window-size=1320,2868', f'--screenshot={OUT}', 'file://' + tmp], capture_output=True, timeout=60)
print(OUT)

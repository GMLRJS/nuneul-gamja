"""눈을감자 1.1 앱스토어 2번 스크린샷: 실제 화장실에서 변기 안쪽을 가린 장면(사용자 촬영 영상 1초 장면) + 제목."""
import os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
TITLE = sys.argv[2] if len(sys.argv) > 2 else '변기 안쪽만 딱 가려요'
html = f'''<meta charset=utf-8><style>
html,body{{margin:0;width:1320px;height:2868px;background:#F2EEE6;font-family:"Apple SD Gothic Neo"}}
h1{{position:absolute;top:250px;width:100%;text-align:center;margin:0;font-size:66px;font-weight:800;color:#1d1a24;letter-spacing:-1px}}
img{{position:absolute;top:460px;left:40px;width:1240px;height:2204px;object-fit:cover;border-radius:28px}}
</style><h1>{TITLE}</h1><img src="file://{HERE}/screenshots_1.1/src_실사용.jpg">'''
tmp = '/private/tmp/claude-501/s/575264046171/scratchpad/real_shot.html'; open(tmp, 'w').write(html)
out = f'{HERE}/screenshots_1.1/2_실사용.png'
subprocess.run([sys.argv[1], '--headless=new', '--hide-scrollbars', '--force-device-scale-factor=1', '--allow-file-access-from-files', '--window-size=1320,2868', f'--screenshot={out}', 'file://' + tmp], capture_output=True, timeout=60)
print(out)

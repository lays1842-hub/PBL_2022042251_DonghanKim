"""Render waveform.csv with Pillow; no plotting framework is required."""
from pathlib import Path
import csv
from PIL import Image, ImageDraw

rows = list(csv.DictReader(Path("waveform.csv").open(encoding="utf-8")))
time_us = [int(r["time_ns"]) / 1000 for r in rows]
switches = [int(r["switches"]) for r in rows]
duty = [int(r["duty"]) for r in rows]
pwm = [int(r["pwm_out"]) for r in rows]

W, H = 1400, 720
LEFT, RIGHT = 90, W - 30
img = Image.new("RGB", (W, H), "white")
draw = ImageDraw.Draw(img)

def xmap(t):
    return LEFT + int((t - time_us[0]) * (RIGHT - LEFT) / (time_us[-1] - time_us[0]))

def step_points(values, top, bottom, vmax):
    pts = []
    for i, (t, value) in enumerate(zip(time_us, values)):
        x = xmap(t)
        y = bottom - int(value * (bottom - top) / vmax)
        if i:
            pts.append((x, pts[-1][1]))
        pts.append((x, y))
    return pts

def panel(top, bottom, label, ticks):
    draw.rectangle((LEFT, top, RIGHT, bottom), outline="#444444", width=2)
    draw.text((12, (top + bottom) // 2), label, fill="#111111")
    for value, y in ticks:
        draw.line((LEFT, y, RIGHT, y), fill="#dddddd")
        draw.text((45, y - 7), str(value), fill="#555555")

draw.text((LEFT, 18), "Option B integration: switches -> MMIO duty -> PWM output", fill="#111111")

panel(70, 330, "8-bit value", [(0, 330), (64, 265), (128, 200), (255, 70)])
draw.line(step_points(switches, 70, 330, 255), fill="#276bd1", width=3)
draw.line(step_points(duty, 70, 330, 255), fill="#dc5737", width=2)
draw.rectangle((LEFT + 15, 86, LEFT + 30, 101), fill="#276bd1")
draw.text((LEFT + 38, 86), "switches", fill="#111111")
draw.rectangle((LEFT + 135, 86, LEFT + 150, 101), fill="#dc5737")
draw.text((LEFT + 158, 86), "PWM duty register", fill="#111111")

panel(390, 620, "pwm_out", [(0, 620), (1, 390)])
draw.line(step_points(pwm, 390, 620, 1), fill="#18864b", width=2)

for t in range(0, 13):
    x = xmap(t)
    draw.line((x, 620, x, 627), fill="#333333")
    draw.text((x - 8, 635), str(t), fill="#333333")
draw.text(((LEFT + RIGHT) // 2 - 55, 675), "simulation time (us)", fill="#111111")

for t, label in [(0.2, "duty 0"), (3.2, "duty 64"), (6.2, "duty 128"), (9.2, "duty 255")]:
    draw.text((xmap(t), 350), label, fill="#333333")

out = Path("docs/waveform_profile.png")
out.parent.mkdir(exist_ok=True)
img.save(out)
print(out)

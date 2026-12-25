"""Dessine le logo et les fonds d'icône de Turbo Toupie (SVG), sans police ni image extérieure.

1. python tools/marque.py
2. godot --path . --script tools/marque.gd      (images finales, avec le kart en 3D)
3. python tools/marque.py ico                   (icone.ico pour Windows)
"""
import math
import os
import struct
import sys

ICI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "marque")
ENCRE, JAUNE, ORANGE, CREME, TURQ, ROSE = "#2B2350", "#FFD23F", "#FF6A2B", "#FFF6E3", "#2FC4C0", "#FF5A8F"

# Lettres tracées par leur ligne centrale (hauteur 120) : (chemin, largeur).
LETTRES = {
    "T": ("M0,0 H84 M42,0 V120", 84),
    "U": ("M0,0 V74 C0,136 80,136 80,74 V0", 80),
    "R": ("M0,120 V0 H40 C86,0 86,66 40,66 H0 M40,66 L78,120", 78),
    "B": ("M0,0 V120 H40 C88,120 88,58 40,58 H0 M40,58 C80,58 80,0 36,0 H0", 76),
    "P": ("M0,120 V0 H42 C90,0 90,70 42,70 H0", 78),
    "E": ("M70,0 H0 V120 H70 M0,60 H58", 70),
}
TRAIT = 36
ECART = 50


def roue(cx, cy, r):
    s = f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#3A3358"/><circle cx="{cx}" cy="{cy}" r="{r * .82:.1f}" fill="none" stroke="#5A5282" stroke-width="5"/>'
    for i in range(16):
        a = math.tau * i / 16
        s += f'<line x1="{cx + math.cos(a) * r * .9:.1f}" y1="{cy + math.sin(a) * r * .9:.1f}" x2="{cx + math.cos(a) * r:.1f}" y2="{cy + math.sin(a) * r:.1f}" stroke="{ENCRE}" stroke-width="7"/>'
    s += f'<circle cx="{cx}" cy="{cy}" r="{r * .6:.1f}" fill="{CREME}"/><circle cx="{cx}" cy="{cy}" r="{r * .5:.1f}" fill="{ROSE}"/>'
    for i in range(5):
        a = math.tau * i / 5 - .5
        s += f'<line x1="{cx}" y1="{cy}" x2="{cx + math.cos(a) * r * .48:.1f}" y2="{cy + math.sin(a) * r * .48:.1f}" stroke="{CREME}" stroke-width="10" stroke-linecap="round"/>'
    return s + f'<circle cx="{cx}" cy="{cy}" r="{r * .17:.1f}" fill="{JAUNE}"/>'


# Toupie : corps centré en x = 0, de y = -34 (bouton) à y = 138 (pointe).
CORPS = "M-56,38 C-56,14 -30,6 0,6 C30,6 56,14 56,38 C56,74 20,104 0,138 C-20,104 -56,74 -56,38 Z"


def toupie():
    return (f'<line x1="0" y1="-22" x2="0" y2="14" stroke="{CREME}" stroke-width="17" stroke-linecap="round"/><circle cx="0" cy="-26" r="15" fill="{ROSE}"/>'
            f'<path d="{CORPS}" fill="{TURQ}"/><path d="M-56,38 C-56,14 -30,6 0,6 C30,6 56,14 56,38 C40,52 -40,52 -56,38 Z" fill="#46D3D0"/>'
            f'<path d="M-55,46 C-38,60 38,60 55,46 C53,58 47,68 40,77 C22,86 -22,86 -40,77 C-47,68 -53,58 -55,46 Z" fill="{ROSE}"/>'
            f'<ellipse cx="-24" cy="24" rx="15" ry="6" fill="#FFFFFF" opacity="0.8"/>')


def mot(texte, x, y, degrade):
    contour, couleur, reflet = "", "", ""
    for c in texte:
        if c == "O":
            x += 12
            cx = x + 52
            contour += f'<circle cx="{cx}" cy="{y + 60}" r="{70 + 17}" fill="{ENCRE}"/>'
            couleur += roue(cx, y + 60, 72)
            x += 104 + ECART + 12
        elif c == "I":
            cx = x + 50
            t = f'<g transform="translate({cx},{y + 4}) rotate(9)">'
            contour += t + f'<path d="{CORPS}" fill="{ENCRE}" stroke="{ENCRE}" stroke-width="34" stroke-linejoin="round"/><line x1="0" y1="-24" x2="0" y2="14" stroke="{ENCRE}" stroke-width="58" stroke-linecap="round"/></g>'
            couleur += t + toupie() + "</g>"
            x += 100 + ECART + 4
        else:
            d, l = LETTRES[c]
            t = f'<g transform="translate({x},{y})">'
            base = f'<path d="{d}" fill="none" stroke-linecap="round" stroke-linejoin="round"'
            contour += t + f'{base} stroke="{ENCRE}" stroke-width="{TRAIT + 34}"/></g>'
            couleur += t + f'{base} stroke="{degrade[1]}" stroke-width="{TRAIT}"/></g>'
            couleur += f'<g transform="translate({x},{y - 4})">{base} stroke="{degrade[0]}" stroke-width="{TRAIT - 9}"/></g>'
            reflet += f'<g transform="translate({x - 6},{y - 10})">{base} stroke="#FFFFFF" stroke-width="5" opacity="0.75"/></g>'
            x += l + ECART
    return contour, couleur + reflet, x


def logo():
    c1, k1, _ = mot("TURBO", 250, 70, (JAUNE, ORANGE))
    c2, k2, _ = mot("TOUPIE", 170, 268, ("#FFFFFF", "#8FE6E3"))
    lignes = ""
    for x, y, l, c in ((20, 90, 150, ORANGE), (70, 135, 110, JAUNE), (0, 180, 160, ROSE), (15, 300, 80, JAUNE), (-20, 345, 110, TURQ)):
        lignes += f'<line x1="{x}" y1="{y}" x2="{x + l}" y2="{y}" stroke="{ENCRE}" stroke-width="34" stroke-linecap="round"/><line x1="{x}" y1="{y}" x2="{x + l}" y2="{y}" stroke="{c}" stroke-width="16" stroke-linecap="round"/>'
    ombre = f'<g transform="translate(0,14)">{c1}{c2}</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1100 580" width="1100" height="580"><g transform="translate(62,86) rotate(-4) skewX(-7)">'
            f'{lignes}{ombre}{c1}{c2}{k1}{k2}</g></svg>')


def soleil(rond):
    s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024"><defs><clipPath id="c"><rect width="1024" height="1024" rx="{rond}"/></clipPath></defs><g clip-path="url(#c)"><rect width="1024" height="1024" fill="#149FB5"/>'
    for i in range(14):
        a, b = math.tau * i / 14, math.tau * (i + .5) / 14
        s += f'<path d="M512,560 L{512 + 1100 * math.cos(a):.0f},{560 + 1100 * math.sin(a):.0f} L{512 + 1100 * math.cos(b):.0f},{560 + 1100 * math.sin(b):.0f} Z" fill="#46D3D0"/>'
    return s + "</g></svg>"


def cadre():
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024"><rect x="20" y="20" width="984" height="984" rx="205" fill="none" stroke="{ENCRE}" stroke-width="40"/></svg>'


def seule():
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-100 -70 200 230" width="800" height="920"><path d="{CORPS}" fill="{ENCRE}" stroke="{ENCRE}" stroke-width="26" stroke-linejoin="round"/><line x1="0" y1="-24" x2="0" y2="14" stroke="{ENCRE}" stroke-width="50" stroke-linecap="round"/>{toupie()}</svg>'


def ico():
    images = [(t, open(os.path.join(ICI, f"ico_{t}.png"), "rb").read()) for t in (256, 128, 64, 48, 32, 16)]
    pos = 6 + 16 * len(images)
    tete = struct.pack("<HHH", 0, 1, len(images))
    for t, d in images:
        tete += struct.pack("<BBBBHHII", t % 256, t % 256, 0, 0, 1, 32, len(d), pos)
        pos += len(d)
    with open(os.path.join(ICI, "icone.ico"), "wb") as f:
        f.write(tete + b"".join(d for _, d in images))
    for t, _ in images:
        os.remove(os.path.join(ICI, f"ico_{t}.png"))


if __name__ == "__main__":
    os.makedirs(ICI, exist_ok=True)
    if "ico" in sys.argv:
        ico()
    else:
        for nom, s in (("logo", logo()), ("fond", soleil(210)), ("fond_plein", soleil(0)), ("cadre", cadre()), ("toupie", seule())):
            with open(os.path.join(ICI, nom + ".svg"), "w", encoding="utf-8", newline="\n") as f:
                f.write(s)

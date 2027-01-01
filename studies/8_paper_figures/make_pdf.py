from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Image, Paragraph, PageBreak, Spacer, Table, TableStyle
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.units import mm
from reportlab.lib import colors
from PIL import Image as P
import re, glob, sys
# Usage: python make_pdf.py <paper2 folder>  ->  figures/Paper2_figures_with_captions.pdf (review copy, 220 dpi)
P.MAX_IMAGE_PIXELS = None; root = sys.argv[1]; d = '/usr/share/fonts/truetype/liberation/LiberationSans-'
for n, f in (('L', 'Regular'), ('LB', 'Bold')): pdfmetrics.registerFont(TTFont(n, d + f + '.ttf'))
pdfmetrics.registerFontFamily('L', normal='L', bold='LB', italic='L', boldItalic='LB')
b = ParagraphStyle('b', fontName='L', fontSize=8.5, leading=11); h = ParagraphStyle('h', fontName='LB', fontSize=13, leading=17, spaceAfter=6)
fmt = lambda s: re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', s.replace('&', '&amp;').replace('<', '&lt;'))
S = []; txt = open(root + '/figures/captions.md', encoding='utf8').read().split('\n\n'); first = True
for p in txt:
    p = p.strip()
    if not p: continue
    if p.startswith('#'): S.append(Paragraph(fmt(p.lstrip('# ')), h)); continue
    m = re.match(r'\*\*Fig\. (S?\d+)\*\*', p)
    if p.startswith('|'):
        r = [[Paragraph(fmt(c.strip()), ParagraphStyle('t', parent=b, fontSize=7.5, leading=9)) for c in l.strip('|').split('|')] for l in p.split('\n') if not l.startswith('|--')]
        S += [Table(r, repeatRows=1, style=TableStyle([('LINEABOVE', (0, 0), (-1, 0), .7, colors.black), ('LINEBELOW', (0, 0), (-1, 0), .4, colors.black), ('LINEBELOW', (0, -1), (-1, -1), .7, colors.black), ('VALIGN', (0, 0), (-1, -1), 'TOP')])), Spacer(1, 8)]; continue
    if m:
        f = glob.glob(f'{root}/figures/Figure_{m[1]}_*.png')[0]; i = P.open(f).convert('RGB'); i.thumbnail((1645, 2400)); o = root + '/figures/_' + m[1] + '.jpg'; i.save(o, quality=93); w = (175 if m[1] == '1' else 190) * mm
        S += [PageBreak(), Image(o, w, w * i.height / i.width), Spacer(1, 5)]
    S += [Paragraph(fmt(p), b), Spacer(1, 6)]
SimpleDocTemplate(root + '/figures/Paper2_figures_with_captions.pdf', pagesize=A4, leftMargin=10*mm-6, rightMargin=10*mm-6, topMargin=10*mm, bottomMargin=9*mm, title='Paper 2: figures and captions').build(S)

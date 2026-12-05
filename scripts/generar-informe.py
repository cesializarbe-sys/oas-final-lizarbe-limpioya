# Genera docs/informe.pdf desde informe.plantilla.md y las evidencias.
# Uso: python scripts/generar-informe.py   (necesita Node.js y Microsoft Edge)
import pathlib, re, shutil, subprocess

docs = pathlib.Path(__file__).resolve().parent.parent / 'docs'
md = (docs / 'informe.plantilla.md').read_text(encoding='utf-8')

def evidencia(m):
    lines = (docs / 'evidencias' / m[1]).read_text(encoding='utf-8-sig', errors='replace').rstrip().splitlines()
    if m[1] == 'fase6-hpa.txt':
        rows = [l for l in lines[1:lines.index('')]]
        replicas = [l.split()[-2] for l in rows]
        # primera fila, cada cambio de replicas, el pico de carga y la ultima
        keep = {0, len(rows) - 1, 2} | {i for i in range(1, len(rows)) if replicas[i] != replicas[i - 1]}
        keep |= {next(i for i, l in enumerate(rows) if '[sin-carga]' in l)}
        lines = lines[:1] + [rows[i] for i in sorted(keep)]
    return '```\n' + '\n'.join(lines[:55]) + '\n```'

md = re.sub(r'\{\{([\w.-]+)\}\}', evidencia, md)
(docs / 'informe.md').write_text(md, encoding='utf-8')

npx = shutil.which('npx.cmd') or shutil.which('npx')
body = subprocess.run([npx, '--yes', 'marked@16', '--gfm', '--breaks', '-i', str(docs / 'informe.md')],
                      capture_output=True, text=True, encoding='utf-8', check=True).stdout
css = """@page{size:A4;margin:14mm}body{font-family:Segoe UI,Arial,sans-serif;font-size:10.5pt;line-height:1.35;color:#111}
h1{font-size:19pt}h2{font-size:14pt;border-bottom:1px solid #999}h3{font-size:11.5pt}
pre{background:#f3f4f6;padding:6px;font-size:6.8pt;white-space:pre-wrap;word-break:break-all}
table{border-collapse:collapse;width:100%;font-size:9pt}td,th{border:1px solid #bbb;padding:3px 5px;text-align:left}
img{max-width:100%;max-height:110mm;display:block;margin:6px auto}blockquote{border-left:4px solid #b45309;margin:0;padding:4px 10px;background:#fffbeb}
.salto{page-break-after:always}h3{page-break-after:avoid}"""
html = docs / '_informe.html'
html.write_text(f'<!doctype html><meta charset="utf-8"><style>{css}</style>{body}', encoding='utf-8')
edge = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
subprocess.run([edge, '--headless', '--disable-gpu', '--no-pdf-header-footer',
                f'--print-to-pdf={docs / "informe.pdf"}', html.as_uri()], check=True, capture_output=True)
html.unlink()
pages = len(re.findall(rb'/Type\s*/Page[^s]', (docs / 'informe.pdf').read_bytes()))
print(f'informe.pdf generado: {pages} paginas (maximo 15)')

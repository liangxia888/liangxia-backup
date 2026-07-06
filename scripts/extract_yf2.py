import pdfplumber
pdf = pdfplumber.open(r'D:\OpenClaw\data\.openclaw\workspace\data\henan2026_physics.pdf')
print(f"Pages: {len(pdf.pages)}")
for i, page in enumerate(pdf.pages):
    text = page.extract_text()
    if text:
        lines = text.split('\n')
        print(f"Page {i}: {len(lines)} lines")
        for line in lines[:10]:
            print(f"  RAW: {repr(line)}")
    else:
        print(f"Page {i}: no text")
pdf.close()

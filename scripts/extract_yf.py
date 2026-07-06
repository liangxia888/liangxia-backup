import pdfplumber
pdf = pdfplumber.open(r'D:\OpenClaw\data\.openclaw\workspace\data\henan2026_physics.pdf')
for page in pdf.pages:
    text = page.extract_text()
    if text:
        for line in text.split('\n'):
            parts = line.split()
            if len(parts) >= 2:
                try:
                    score = int(parts[0])
                    if 460 <= score <= 480:
                        print(line)
                except:
                    pass
pdf.close()

import subprocess
r = subprocess.run(['tasklist', '/FI', 'IMAGENAME eq python.exe'], capture_output=True, text=True)
for line in r.stdout.split('\n'):
    if 'python' in line:
        print(line.strip())
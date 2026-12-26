"""The pictures of every weapon and special move. Run it to write them to assets/ui/."""
K='#0d0a26'
S=f'stroke="{K}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"'
def bullet(x,y,r,s=1): return f'<g transform="translate({x} {y}) rotate({r}) scale({s})"><path d="M-11 -6H6V6H-11Z" fill="#ffc53a" {S}/><path d="M6 -6C14 -5 18 -2 19 0C18 2 14 5 6 6Z" fill="#e0793a" {S}/></g>'
I={
'gun_mg':f'''<g transform="rotate(-16 50 50)"><path d="M40 36H84V45H40Z M40 53H84V62H40Z" fill="#8f9bd0" {S}/><g fill="{K}"><circle cx="50" cy="40.500" r="2.200"/><circle cx="59" cy="40.500" r="2.200"/><circle cx="68" cy="40.500" r="2.200"/><circle cx="50" cy="57.500" r="2.200"/><circle cx="59" cy="57.500" r="2.200"/><circle cx="68" cy="57.500" r="2.200"/></g><path d="M8 30L16 26H42V72H16L8 66Z" fill="#5f6bb0" {S}/><path d="M16 36H34" stroke="#c9d2ff" stroke-width="4"/><path d="M18 72L14 88H34L36 72Z" fill="#ffb52a" {S}/><path d="M84 41l11 -7l-2 9l6 6l-6 5l3 9l-12 -6z" fill="#ffe36a" {S}/></g>''',
'gun_scatter':f'''<g transform="rotate(-10 50 50)"><path d="M34 24H70L74 40H34Z M34 60H74L70 76H34Z" fill="#8f9bd0" {S}/><path d="M34 40H76V60H34Z" fill="#aab4e4" {S}/><path d="M6 30L18 24H38V76H18L6 70Z" fill="#c8552e" {S}/><path d="M16 38H30" stroke="#ffc49a" stroke-width="4"/><g fill="#ffd24a" stroke="{K}" stroke-width="3.500"><circle cx="85" cy="22" r="5"/><circle cx="90" cy="39" r="5"/><circle cx="92" cy="57" r="5"/><circle cx="86" cy="76" r="5"/></g></g>''',
'gun_pulse':f'''<g transform="rotate(-16 50 50)"><path d="M34 42H72V58H34Z" fill="#59629e" {S}/><path d="M42 32H49V68H42Z M55 34H62V66H55Z M68 36H75V64H68Z" fill="#2fd8ff" {S}/><path d="M6 34L16 28H36V72H16L6 66Z" fill="#7bb52c" {S}/><path d="M14 38H28" stroke="#e2ffa0" stroke-width="4"/><path d="M17 72L15 87H32L33 72Z" fill="#4a3a86" {S}/><circle cx="87" cy="50" r="10" fill="#c9fbff" {S}/></g>''',
'sp_storm':f'''<path d="M12 22C24 10 76 10 88 22C76 36 24 36 12 22Z" fill="#6fe9ff" {S}/><path d="M22 42C32 32 70 32 80 42C70 54 32 54 22 42Z" fill="#35c9f2" {S}/><path d="M32 60C40 52 62 52 70 60C62 70 40 70 32 60Z" fill="#1f9fd8" {S}/><path d="M42 76C46 71 56 71 60 76C57 84 53 90 50 94C47 90 44 84 42 76Z" fill="#1878b8" {S}/>{bullet(20,58,-35,.95)}{bullet(80,64,28,.95)}{bullet(52,28,8,.95)}''',
'sp_stampede':f'''<path d="M4 34H26 M2 52H22 M6 70H26" stroke="#ffb27a" stroke-width="6" stroke-linecap="round"/><path d="M26 30C36 16 56 18 66 30L80 40C86 46 86 58 78 64L60 70C52 82 36 84 28 74C22 60 20 44 26 30Z" fill="#3f8fb4" {S}/><path d="M66 32C74 26 82 14 82 4C94 16 94 34 82 44Z" fill="#fff0cc" {S}/><path d="M56 26C58 20 62 16 64 10C70 18 70 26 66 32Z" fill="#fff0cc" {S}/><path d="M34 28C28 20 28 12 32 8C40 12 44 18 44 24Z" fill="#2c6f92" {S}/><path d="M54 42L66 46L56 51Z" fill="#ffe14a" stroke="{K}" stroke-width="3.500"/><path d="M64 62L78 58" stroke="{K}" stroke-width="4"/><path d="M90 52C96 60 96 72 88 80 M80 74C82 80 80 86 76 90" stroke="#ff7a3a" stroke-width="6" fill="none" stroke-linecap="round"/>''',
'sp_venom':f'''<g fill="#8fd42a" {S}><path d="M10 92C2 78 6 68 16 64L32 74C26 78 26 86 28 92Z"/><path d="M14 64C8 52 14 42 24 40L36 54C30 56 30 64 32 70Z"/><path d="M24 40C22 26 32 18 42 20L46 38C40 38 38 46 38 52Z" fill="#5a4a9a"/><path d="M42 20C52 10 66 14 70 24L60 38C56 34 50 34 46 38Z"/></g><path d="M62 18C80 14 90 28 88 40C86 50 80 56 74 60C78 50 74 42 60 38Z" fill="#8ff4ff" {S}/><path d="M74 66C80 74 84 78 84 84C84 90 79 95 73 95C67 95 62 90 62 84C62 78 68 74 74 66Z" fill="#6dff5a" {S}/><path d="M69 82C68 86 70 89 73 90" stroke="#e6ffd8" stroke-width="3.500" fill="none"/>'''}

NAMES = {'gun_mg': 'weapon_machine_gun', 'gun_scatter': 'weapon_scattergun', 'gun_pulse': 'weapon_pulse_blaster',
         'sp_storm': 'ability_bullet_storm', 'sp_stampede': 'ability_stampede', 'sp_venom': 'ability_venom_sting'}

if __name__ == '__main__':
    import os
    from playwright.sync_api import sync_playwright
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'ui')
    with sync_playwright() as p:
        b = p.chromium.launch(channel='chrome', args=['--no-sandbox']); g = b.new_page(viewport={'width': 256, 'height': 256})
        for key, name in NAMES.items():
            g.set_content(f'<body style="margin:0;background:transparent"><svg width="256" height="256" viewBox="0 0 100 100" style="display:block">{I[key]}</svg>')
            g.screenshot(path=os.path.join(out, name + '.png'), omit_background=True)
        b.close()

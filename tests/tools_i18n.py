# Tradução do jogo (inglês). O texto em português é a chave.
#   python3 tests/tools_i18n.py extrair   -> locale/en/<parte>.json (frase -> tradução)
# Mantém as traduções já feitas e acrescenta as frases novas com "". O jogo lê
# esses arquivos direto (I18n.gd); frase sem tradução aparece em português.
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
FONTES = 'locale/en'

# Chaves de dados que não são texto para ler (padrões, ids, exemplos de regex).
SKIP_KEYS = {'_doc', 'name', 'group', 'sprite', 'attack_regex', 'attack_examples', 'accepted',
             'rejected', 'solution', 'id', 'kind', 'pattern', 'mode', 'npc', 'requires', 'reward'}
SKIP_CALLS = ('preload(', 'load(', 'get_node', 'has_method', 'is_action', '.connect(', 'add_theme_',
              'emit_signal', 'has_node', 'find_children', 'get_first_node', 'set_meta', 'get_meta',
              'add_to_group', 'is_in_group', 'push_error', 'print(', 'flag(', 'set_flag(', 'tween_property')

LIT = re.compile(r'"((?:[^"\\]|\\.)*)"')

def unescape(s):
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == '\\' and i + 1 < len(s):
            n = s[i + 1]
            out.append({'n': '\n', 't': '\t', '"': '"', "'": "'", '\\': '\\'}.get(n, '\\' + n))
            i += 2
        else:
            out.append(c)
            i += 1
    return ''.join(out)

def human(s):
    if not s.strip() or 'res://' in s or 'user://' in s:
        return False
    # palavra solta: entra se for Maiúscula, TODA MAIÚSCULA ou tiver acento
    # (identificadores são minúsculos, com _ ou /)
    if re.fullmatch(r'[\w/.:%-]*', s):
        word = s.rstrip(':')
        if not (re.fullmatch(r'[A-ZÀ-Ú][a-zà-ú]+', word) or re.fullmatch(r'[A-ZÀ-Ú]{3,}', word)
                or (re.search(r'[à-úÀ-Ú]', word) and '_' not in word and '/' not in word)):
            return False
    return bool(re.search(r'[A-Za-zÀ-ú]{2,}', s))

def from_code():
    found = []
    for f in sorted(glob.glob('scripts/**/*.gd', recursive=True)):
        for line in open(f, encoding='utf-8'):
            code = line.split('#', 1)[0] if not re.search(r'"[^"]*#', line) else line
            if any(k in code for k in SKIP_CALLS):
                continue
            for m in LIT.finditer(code):
                s = unescape(m.group(1))
                # dentro de I18n.t("...") entra sempre (mesmo curto, como " e ")
                marked = code[max(0, m.start() - 7):m.start()] == 'I18n.t(' or code[max(0, m.start() - 3):m.start()] == '_t('
                if human(s) or (marked and s.strip()):
                    found.append(s)
    return found

def from_data(path):
    found = []
    def walk(x, key=''):
        if isinstance(x, dict):
            for k, v in x.items():
                if k not in SKIP_KEYS:
                    walk(v, k)
        elif isinstance(x, list):
            for v in x:
                walk(v, key)
        elif isinstance(x, str) and human(x):
            found.append(x)
    walk(json.load(open(path, encoding='utf-8')))
    return found

PARTS = {
    'codigo': from_code,
    'desafios': lambda: from_data('data/challenges.json'),
    'biblioteca': lambda: from_data('data/biblioteca.json'),
    'missoes': lambda: from_data('data/missoes.json'),
}

def extrair():
    os.makedirs(FONTES, exist_ok=True)
    seen = set()
    for part, fn in PARTS.items():
        path = f'{FONTES}/{part}.json'
        old = json.load(open(path, encoding='utf-8')) if os.path.exists(path) else {}
        new = {}
        for s in fn():
            if s in seen:
                continue
            seen.add(s)
            new[s] = old.get(s, '')
        json.dump(new, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        print(f'{part}: {len(new)} frases, {sum(1 for v in new.values() if not v)} sem tradução')

if __name__ == '__main__':
    {'extrair': extrair}[sys.argv[1]]()

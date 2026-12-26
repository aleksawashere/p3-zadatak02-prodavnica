#!/usr/bin/env bash
# ITEH P3 – automatska provera (prodavnica)
# Pokreće se iz root-a aplikacije (folder sa package.json), dok aplikacija radi u Docker-u:
#   chmod +x provera.sh
#   sudo ./provera.sh pg20220043
if [[ $# -ne 1 ]]; then echo "Upotreba: sudo $0 <username>"; exit 1; fi
python3 - "$1" <<'PY'
import json, os, re, subprocess, sys, urllib.request, urllib.error, http.cookiejar, zipfile, glob

U = sys.argv[1].lower() if len(sys.argv) > 1 else ""
if not re.fullmatch(r"[a-z]{2}[0-9]{8}", U):
    print("[GREŠKA] Username mora biti u formatu dve slovne oznake i osam cifara. Primer: pg20220043")
    sys.exit(1)

N = 5
SCORES = {i: (0.0, "") for i in range(1, N + 1)}


def setp(i, score, note):
    SCORES[i] = (round(min(max(score, 0.0), 1.0), 2), note)


def sh(cmd):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    return r.returncode, (r.stdout or "") + (r.stderr or "")


def read(path):
    try:
        return open(path, encoding="utf-8").read()
    except Exception:
        return ""


def find_compose():
    for f in ("compose.yaml", "compose.yml", "docker-compose.yaml", "docker-compose.yml"):
        if os.path.isfile(f):
            return f
    return None


CFILE = find_compose()
CJ = {}
CVALID = False
if CFILE:
    rc, out = sh(f"docker compose -f {CFILE} config --format json")
    if rc == 0:
        try:
            CJ = json.loads(out[out.index("{"):])
            CVALID = True
        except Exception:
            pass


def svc(name):
    return CJ.get("services", {}).get(name, {}) if CVALID else {}


def svc_port(name, pub, target):
    for p in svc(name).get("ports", []) or []:
        if isinstance(p, dict) and str(p.get("published")) == str(pub) and str(p.get("target")) == str(target):
            return True
    return False


def svc_has_ports(name):
    return bool(svc(name).get("ports"))


def svc_block(name):
    """Sirovi tekst bloka servisa iz compose fajla (docker compose config ne čuva env_file)."""
    lines = read(CFILE).splitlines() if CFILE else []
    out, inside = [], False
    for l in lines:
        if re.match(rf"^\s{{2}}{re.escape(name)}\s*:\s*$", l):
            inside = True
            continue
        if inside and re.match(r"^\s{0,2}[A-Za-z0-9_.-]+\s*:", l):
            break
        if inside:
            out.append(l)
    return "\n".join(out)


def svc_env_file(name, want):
    block = svc_block(name)
    if "env_file" not in block:
        return False
    return re.search(rf"(\./)?{re.escape(want)}\b", block) is not None


def svc_networks(name):
    n = svc(name).get("networks") or {}
    return set(n if isinstance(n, list) else n.keys())


def explicit_net(want):
    for key, v in (CJ.get("networks") or {}).items():
        if isinstance(v, dict) and v.get("name") == want:
            # proveravamo da je ime zaista zadato u fajlu, a ne samo generisano
            return re.search(rf"^\s+name\s*:\s*[\"']?{re.escape(want)}[\"']?\s*$", read(CFILE), re.M) is not None
    return False


def dep_ok(name, dep, cond):
    d = svc(name).get("depends_on") or {}
    if isinstance(d, list):
        return dep in d and cond in ("", "service_started")
    x = d.get(dep)
    return x is not None and (cond == "" or (x or {}).get("condition", "service_started") == cond)


def vol_ok(name, target, src_suffix=""):
    for v in svc(name).get("volumes", []) or []:
        if isinstance(v, dict) and v.get("target") == target:
            if not src_suffix or str(v.get("source", "")).endswith(src_suffix):
                return True
    return False


def named_vol_ok(name, target, want):
    for v in svc(name).get("volumes", []) or []:
        if isinstance(v, dict) and v.get("type") == "volume" and v.get("target") == target and want in str(v.get("source", "")):
            return True
    return False


def healthcheck(name):
    return svc(name).get("healthcheck") or {}


def hc_test_ok(name, user, db):
    text = " ".join(map(str, healthcheck(name).get("test", [])))
    return all(x in text for x in ("pg_isready", "-U", user, "-d", db))


def running(cont):
    rc, out = sh(f"docker inspect -f '{{{{.State.Running}}}}' {cont}")
    return rc == 0 and out.strip() == "true"


def exists(kind, name):
    return sh(f"docker {kind} inspect {name}")[0] == 0


def env_val(path, key):
    for line in read(path).splitlines():
        m = re.match(rf"^\s*{key}\s*=\s*(.*)$", line)
        if m:
            return m.group(1).strip().strip("\"'")
    return ""


class Http:
    def __init__(self):
        self.jar = http.cookiejar.CookieJar()
        self.op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(self.jar))

    def req(self, method, url, body=None):
        data = json.dumps(body).encode() if body is not None else None
        r = urllib.request.Request(url, data=data, method=method, headers={"Content-Type": "application/json"})
        try:
            with self.op.open(r, timeout=60) as resp:
                return resp.status, resp.read().decode("utf-8", "replace")
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode("utf-8", "replace")
        except Exception as e:
            return 0, str(e)

    def json(self, method, url, body=None):
        st, txt = self.req(method, url, body)
        try:
            return st, json.loads(txt)
        except Exception:
            return st, None


class _NoRedir(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def noredir(url, cookies=None):
    """GET bez praćenja preusmerenja – vraća (status, Location)."""
    op = urllib.request.build_opener(_NoRedir, *( [urllib.request.HTTPCookieProcessor(cookies)] if cookies is not None else []))
    try:
        with op.open(urllib.request.Request(url), timeout=60) as r:
            return r.status, r.headers.get("Location", "")
    except urllib.error.HTTPError as e:
        return e.code, e.headers.get("Location", "")
    except Exception as e:
        return 0, str(e)


def psql(cont, user, db, q):
    rc, out = sh(f'docker exec {cont} psql -U {user} -d {db} -tAc "{q}"')
    return out.strip() if rc == 0 else ""


def sections(path, names):
    """Vraća listu True/False – da li svaka sekcija postoji i ima sadržaj."""
    lines = read(path).splitlines()
    idx = {}
    for i, l in enumerate(lines):
        for n in names:
            if l.strip().upper() == n:
                idx[n] = i
    res = []
    for n in names:
        if n not in idx:
            res.append(False)
            continue
        start = idx[n] + 1
        ends = [v for v in idx.values() if v > idx[n]]
        end = min(ends) if ends else len(lines)
        res.append(any(x.strip() for x in lines[start:end]))
    return res


def strip_html(t):
    return re.sub(r"<!--.*?-->", "", t)


def table_block(src, var, table):
    m = re.search(rf"export\s+const\s+{var}\s*=\s*pgTable\(\s*[\"']{table}[\"']\s*,\s*\{{(.*?)\n\}}\s*\)", src, re.S)
    return m.group(1) if m else ""


def db_columns(cont, db, table):
    out = psql(cont, "student", db, f"SELECT string_agg(column_name, ',') FROM information_schema.columns WHERE table_name='{table}'")
    return set(out.split(",")) if out else set()


def db_fk(cont, db, table, ref):
    out = psql(cont, "student", db, f"SELECT COUNT(*) FROM information_schema.table_constraints tc JOIN information_schema.constraint_column_usage cu ON tc.constraint_name = cu.constraint_name WHERE tc.table_name='{table}' AND tc.constraint_type='FOREIGN KEY' AND cu.table_name='{ref}'")
    return out.isdigit() and int(out) >= 1


def dockerfile_lines():
    return [l.strip() for l in read("Dockerfile").splitlines() if l.strip() and not l.strip().startswith("#")]


def df_has(pattern):
    return any(re.fullmatch(pattern, l, re.I) for l in dockerfile_lines())


def df_index(pattern):
    for i, l in enumerate(dockerfile_lines()):
        if re.fullmatch(pattern, l, re.I):
            return i
    return -1


DF_FROM = r"FROM\s+node:24-alpine"
DF_WORKDIR = r"WORKDIR\s+/app/?"
DF_COPY_PKG = r"COPY\s+package\*\.json\s+(\./|/app/?|\.)"
DF_INSTALL = r"RUN\s+npm\s+(install|i|ci)"
DF_COPY_ALL = r"COPY\s+\.\s+(\.|\./|/app/?)"
DF_EXPOSE = r"EXPOSE\s+3000"
DF_CMD = r"CMD\s*\[\s*\"npm\"\s*,\s*\"run\"\s*,\s*\"dev\"\s*\]"


def df_order_ok():
    a, b, c = df_index(DF_COPY_PKG), df_index(DF_INSTALL), df_index(DF_COPY_ALL)
    return -1 not in (a, b, c) and a < b < c


def healthy(cont):
    rc, out = sh(f"docker inspect -f '{{{{.State.Health.Status}}}}' {cont}")
    return rc == 0 and out.strip() == "healthy"


def finish(task, files):
    total = sum(s for s, _ in SCORES.values())
    summary = f"sumarna-provera-{task}-{U}.txt"
    out = ["=" * 60, f"SUMARNA PROVERA {task.upper()} - {U}", "=" * 60]
    for i in range(1, N + 1):
        s, n = SCORES[i]
        out.append(f"Zahtev {i}: {s:.2f} / 1.00 - {'OK' if s >= 1 else 'Proveriti: ' + n}")
    out += ["-" * 60, f"UKUPNO: {total:.2f} / {N}.00", "=" * 60]
    text = "\n".join(out)
    print(text)
    open(summary, "w", encoding="utf-8").write(text + "\n")
    zname = f"dokazi-{task}-{U}.zip"
    with zipfile.ZipFile(zname, "w", zipfile.ZIP_DEFLATED) as z:
        for pattern in files + [summary]:
            for f in glob.glob(pattern, recursive=True):
                if os.path.isfile(f) and "node_modules" not in f:
                    z.write(f)
    print(f"[OK] Sumarni izveštaj: {summary}")
    print(f"[OK] ZIP sa dokazima: {zname}")
import random, string
# ===================== PRIMER TESTA 1 – Prodavnica =====================
APP, DB, DBNAME, IMG, NET, VOL = "prodavnica-app", "prodavnica-baza", "prodavnica", "prodavnica-web", "prodavnica-mreza", "prodavnica-pgdata"
BASE = "http://localhost:3000"
CAT_LAPTOP, CAT_OPREMA = "00000000-0000-0000-0000-000000000e01", "00000000-0000-0000-0000-000000000e03"
print(f"P3 PRIMER TESTA 1 (PRODAVNICA) – PROVERA - {U}\nDirektorijum: {os.getcwd()}\n")
h = Http()

# 1 – Dockerfile
s = 0.0
s += 0.25 if df_has(DF_COPY_PKG) else 0
s += 0.25 if df_has(DF_INSTALL) else 0
s += 0.2 if df_order_ok() else 0
s += 0.2 if df_has(DF_CMD) else 0
s += 0.1 if exists("image", IMG) else 0
setp(1, s, "Dockerfile: COPY package*.json ./, RUN npm install pre COPY . ., CMD [\"npm\", \"run\", \"dev\"], image prodavnica-web")

# 2 – compose.yaml
s = 0.0
s += 0.2 if CVALID else 0
s += 0.25 if hc_test_ok("database", "student", DBNAME) else 0
s += 0.2 if dep_ok("web", "database", "service_healthy") else 0
s += 0.2 if named_vol_ok("database", "/var/lib/postgresql/data", VOL) and VOL in (CJ.get("volumes") or {}) else 0
s += 0.15 if running(APP) and healthy(DB) else 0
setp(2, s, "compose: healthcheck pg_isready, depends_on service_healthy, volumen prodavnica-pgdata (i deklaracija), kontejneri rade")

# 3 – šema i migracija
s = 0.0
b = table_block(read("src/db/schema.ts"), "products", "products")
if b:
    s += 0.1
    s += 0.05 if re.search(r"id\s*:\s*uuid\([^)]*\)\s*\.primaryKey\(\)\s*\.defaultRandom\(\)", b) else 0
    s += 0.05 if re.search(r"name\s*:\s*varchar\([^)]*150[^)]*\)\s*\.notNull\(\)", b) else 0
    s += 0.05 if re.search(r"price\s*:\s*integer\([^)]*\)\s*\.notNull\(\)", b) else 0
    s += 0.05 if re.search(r"inStock\s*:\s*boolean\(\s*[\"']in_stock[\"']\s*\)\s*\.default\(\s*true\s*\)", b) else 0
    s += 0.15 if re.search(r"categoryId\s*:\s*uuid\(\s*[\"']category_id[\"']\s*\)\s*\.references\(\s*\(\)\s*=>\s*categories\.id\s*\)", b) else 0
s += 0.15 if any('CREATE TABLE "products"' in read(f) for f in glob.glob("src/db/migrations/*.sql")) else 0
cols = db_columns(DB, DBNAME, "products")
s += 0.25 if {"id", "name", "price", "in_stock", "category_id", "created_at"} <= cols else 0
s += 0.15 if db_fk(DB, DBNAME, "products", "categories") else 0
if "category_id" not in cols: s = 0.0
setp(3, s, "tabela products (id, name 150, price, in_stock true, category_id → categories, created_at), migracija, tabela u bazi")

# 4 – ruta i stranica (provera ubacuje dva proizvoda direktno u bazu)
s = 0.0
tag = "".join(random.choices(string.ascii_uppercase, k=5))
n1, n2 = f"AAA PROVERA {tag}", f"ZZZ PROVERA {tag}"
psql(DB, "student", DBNAME, f"INSERT INTO products (name, price, category_id) VALUES ('{n2}', 777, '{CAT_OPREMA}'), ('{n1}', 123456, '{CAT_LAPTOP}')")
st, lst = h.json("GET", f"{BASE}/api/products")
mine = {p.get("name"): p for p in lst if isinstance(p, dict)} if isinstance(lst, list) else {}
s += 0.15 if st == 200 and isinstance(lst, list) else 0
p1 = mine.get(n1, {})
s += 0.2 if p1 and p1.get("price") == 123456 and p1.get("inStock") is True and p1.get("id") else 0
s += 0.15 if p1.get("category") == "Laptopovi" and mine.get(n2, {}).get("category") == "Oprema" else 0
names = [p.get("name", "") for p in lst] if isinstance(lst, list) else []
s += 0.1 if n1 in names and n2 in names and names.index(n1) < names.index(n2) else 0
st, html = h.req("GET", f"{BASE}/proizvodi")
s += 0.4 if st == 200 and n1 in strip_html(html) and n2 in strip_html(html) else 0
setp(4, s, "GET /api/products (id, name, price, inStock, category – ime kategorije, po nazivu), stranica /proizvodi prikazuje proizvode")

# 5 – komponenta
s = 0.0
comp = read("src/components/ProductCard.tsx")
s += 0.2 if re.search(r"export\s+default\s+function\s+ProductCard", comp) and "props." in comp or re.search(r"\(\s*\{", comp) else 0
s += 0.2 if all(re.search(rf"\b{p}\s*\??\s*:", comp) for p in ("name", "price", "category")) else 0
page = read("src/app/proizvodi/page.tsx")
s += 0.25 if re.search(r"import\s+ProductCard\s+from", page) and re.search(r"<ProductCard\b[^>]*(name=|\{\.\.\.)", page, re.S) else 0
s += 0.35 if st == 200 and "123456 RSD" in strip_html(html) else 0
setp(5, s, "komponenta ProductCard (props name, price, category) na /proizvodi, cena kao „<cena> RSD”")

psql(DB, "student", DBNAME, f"DELETE FROM products WHERE name LIKE '%PROVERA {tag}'")
finish("primer1", ["Dockerfile", "compose.yaml", "src/db/schema.ts", "src/db/migrations/*.sql", "src/app/api/products/route.ts",
                   "src/app/proizvodi/page.tsx", "src/components/ProductCard.tsx"])
PY

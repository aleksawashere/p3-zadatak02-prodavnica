# Primer testa 1 – Prodavnica

**Ukupno:** 25 poena (5 zahteva × 5 poena) · **Vreme za rad (naša procena):** 45 minuta

## Opis aplikacije

Prodavnica je delimično gotova Next.js aplikacija sa PostgreSQL bazom, koja radi u Docker-u. Trenutno radi deo sa **kategorijama**: postoji tabela `categories` (sa migracijom i početnim podacima – Laptopovi, Telefoni, Oprema), ruta `GET /api/categories` i početna stranica, koja prikazuje kategorije i link ka stranici sa proizvodima. Stranica `/proizvodi` postoji, ali za sada prikazuje samo naslov.

Vaš zadatak je da aplikaciji dodate **proizvode**.

## Projekat

- Sve komande se pokreću iz root direktorijuma projekta.
- Mesta za dopunu su u fajlovima označena komentarom `ZAHTEV n`. Novi fajlovi se prave na putanjama navedenim u zahtevima.
- Imena (projekat, image, kontejneri, mreža, volumen, baza) su već zadata u fajlovima i ne menjaju se.
- Korisnik, lozinka i ime baze su u `env/database.env`, a adresa baze i adresa servera (`API_URL`) u `env/web.env`.

## Zahtevi

### Zahtev 1 – Dockerfile (5 poena)

Dopuniti `Dockerfile` na mestima označenim komentarima.

- Pre kopiranja ostatka projekta u image kopirati `package.json` i `package-lock.json` i instalirati pakete – da se paketi ne instaliraju ponovo kada se promeni samo kod.
- Kontejner pokreće npm skriptu `dev` (razvojni server). Komandu napisati u obliku niza.

Image se pravi pod imenom `prodavnica-web`.

### Zahtev 2 – compose.yaml (5 poena)

Dopuniti `compose.yaml` na mestima označenim komentarima.

- Podaci baze se čuvaju u imenovanom volumenu `prodavnica-pgdata` (folder sa podacima Postgres-a je `/var/lib/postgresql/data`). Volumen deklarisati na dnu fajla.
- Servis `database` ima proveru zdravlja alatom `pg_isready` za korisnika `student` i bazu `prodavnica` – na svakih 10 sekundi, sa vremenskim ograničenjem od 5 sekundi i najviše 5 pokušaja.
- Servis `web` se pokreće tek kada je baza **zdrava**, a ne samo pokrenuta.

### Zahtev 3 – Šema i migracija (5 poena)

U `src/db/schema.ts` dodati tabelu `products`. Svaki proizvod pripada jednoj kategoriji.

| Polje u kodu | Kolona u bazi | Tip i pravila |
|---|---|---|
| `id` | `id` | uuid, primarni ključ, generiše se automatski |
| `name` | `name` | tekst do 150 znakova, obavezan |
| `price` | `price` | ceo broj, obavezan |
| `inStock` | `in_stock` | logička vrednost, podrazumevano `true`, obavezna |
| `categoryId` | `category_id` | uuid, spoljni ključ ka `categories.id`, obavezan |
| `createdAt` | `created_at` | datum i vreme, podrazumevano trenutno vreme |

Za novu tabelu generisati i primeniti migraciju. Migracija se pokreće **u kontejneru aplikacije**.

### Zahtev 4 – Ruta na backend-u i frontend-u (5 poena)

**Backend** – napraviti rutu `GET /api/products` (`src/app/api/products/route.ts`), koja vraća sve proizvode kao JSON niz, sortiran po nazivu. Svaki element ima polja `id`, `name`, `price`, `inStock` i `category`, gde je `category` **ime** kategorije (a ne njen id).

**Frontend** – stranica `/proizvodi` (`src/app/proizvodi/page.tsx`) učitava proizvode sa ove rute i prikazuje ih. Adresa servera se uzima iz promenljive `API_URL`, a podaci se ne keširaju.

### Zahtev 5 – Komponenta i props (5 poena)

Napraviti komponentu `ProductCard` (`src/components/ProductCard.tsx`) koja prima props `name`, `price` i `category`. Komponenta prikazuje naziv proizvoda, ime kategorije i cenu u obliku `<cena> RSD` (npr. `2500 RSD`).

Stranica `/proizvodi` prikazuje svaki proizvod ovom komponentom.

## Pokretanje i podaci za proveru

- Aplikacija se pokreće Docker Compose-om iz root-a aplikacije (posle zahteva 1 i 2). Posle prvog pokretanja u kontejneru aplikacije izvršiti npm skripte `db:migrate` i `db:seed` – one pripremaju postojeći deo (kategorije). Posle zahteva 3 skripta `db:migrate` se pokreće ponovo.
- Posle zahteva 3 u bazu ubaciti proizvode za proveru:

```bash
docker exec prodavnica-baza psql -U student -d prodavnica -c "INSERT INTO products (name, price, category_id) VALUES ('Lenovo ThinkPad', 120000, '00000000-0000-0000-0000-000000000e01'), ('Samsung Galaxy', 65000, '00000000-0000-0000-0000-000000000e02'), ('Miš Logitech', 2500, '00000000-0000-0000-0000-000000000e03');"
```

Id-jevi kategorija: Laptopovi `…0e01`, Telefoni `…0e02`, Oprema `…0e03`.

## Ocenjivanje

U trenutku provere aplikacija mora da radi u Docker-u: oba kontejnera pokrenuta, baza zdrava. Provera se pokreće iz root-a aplikacije:

```bash
chmod +x provera.sh
sudo ./provera.sh <username>
```

Skripta za svaki zahtev ispisuje ostvareni deo (`1.00 / 1.00` = svih 5 poena).

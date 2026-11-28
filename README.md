# Tmx

Laboratorioharjoitus: kaksi itsenäistä osaa samassa prosessissa.

| Tiedosto | Tehtävä |
| --- | --- |
| `truerat.py` | HTTP-syötti (lomake + lokitus) ja TCP-komentokuuntelija |
| `rat_client.py` | Asiakas TCP-kuuntelijalle |
| `stolen_logs.jsonl` | Loki, syntyy ajossa (ei versioinnissa) |

Molemmat osat ovat **kuuntelijoita tässä koneessa**. Mukana ei ole implanttia,
agenttia eikä mitään, mikä ajautuisi toiselle laitteelle. Komentoja ajaa se
käyttäjätili, jonka alla `truerat.py` pyörii.

## Asennus

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

## Ajo

```bash
RAT_TOKEN=valittu-salaisuus .venv/bin/python truerat.py
```

Tuloste:

```
[+] TCP-kuuntelija 127.0.0.1:9090
[+] HTTP-kuuntelija 127.0.0.1:8080
```

## Asetukset (ympäristömuuttujat)

| Muuttuja | Oletus | Merkitys |
| --- | --- | --- |
| `PHISH_BIND` | `127.0.0.1` | HTTP-kuuntelijan osoite |
| `PHISH_PORT` | `8080` | HTTP-portti |
| `RAT_BIND` | `127.0.0.1` | TCP-kuuntelijan osoite |
| `RAT_PORT` | `9090` | TCP-portti |
| `RAT_TOKEN` | generoitu | Jaettu salaisuus; tulostetaan käynnistyksessä jos puuttuu |
| `LOG_FILE` | `stolen_logs.jsonl` | Lokitiedosto (JSON Lines) |
| `MAX_LOG_BYTES` | `5242880` | Kokoraja, jonka jälkeen loki siirretään `.1`-tiedostoon |
| `COMMAND_TIMEOUT` | `60` | Yhden komennon aikakatkaisu sekunteina |
| `TRUST_PROXY` | `0` | `1` = käytä `X-Forwarded-For`-otsaketta asiakkaan IP:nä |

Osoitteen ollessa `0.0.0.0` portti on auki kaikille, jotka sen verkkoon yltävät.
TCP-puoli vaatii tokenin, HTTP-puoli ei.

## HTTP-osa

`GET /` palauttaa lomakesivun ja kirjaa käynnin. `POST /` kirjaa lomakkeen
kentät (`username`, `password`), evästeen ja refererin. Kaikki muu polku
palauttaa 404, joten skannerien ja esikatselubottien liikenne ei päädy lomakelokiin.

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/
curl -s --data 'username=a@b.c&password=salis' http://127.0.0.1:8080/
cat stolen_logs.jsonl
```

Loki on salaamatonta JSON Lines -muotoa; salasanat ovat siinä sellaisenaan.

## TCP-osa

Kehys: 4 tavua verkkotavujärjestyksessä (`!I`) = hyötykuorman pituus, sitten
hyötykuorma. Ensimmäinen kehys on token, jonka jälkeen jokainen kehys on yksi
komento ja vastaus on stdout + stderr + paluukoodi. `exit`/`quit` sulkee
yhteyden vastaamatta.

```bash
.venv/bin/python rat_client.py 127.0.0.1 --token valittu-salaisuus -c 'id; uname -a'
printf 'pwd\nexit\n' | .venv/bin/python rat_client.py 127.0.0.1 --token valittu-salaisuus
```

Komennot ajetaan `subprocess.run(shell=True)`:lla, joten putkitus ja ohjaus
toimivat. Aikakatkaisu ja 1 MiB tulostekatto ovat voimassa.

## Testaus

```bash
RAT_BIND=127.0.0.1 PHISH_BIND=127.0.0.1 RAT_TOKEN=t .venv/bin/python truerat.py &
.venv/bin/python rat_client.py 127.0.0.1 --token t -c 'echo hei'
.venv/bin/python rat_client.py 127.0.0.1 --token vaara -c 'echo hei'   # unauthorized
```

## Rajoitteet

- Termuxissa ilman rootia tämä ei näe muiden sovellusten dataa, näppäimistöä,
  viestejä eikä työpöytää. Komentotulkki on Termuxin oma.
- HTTP-osa ei tallenna selainta vastaan mitään muuta kuin sen, mitä selain
  lähettää pyynnössä. Sivu ei aja JavaScriptiä eikä yritä ladata tiedostoa.
- Ei TLS:ää. Selain näyttää "ei suojattu" -varoituksen ja osa selaimista
  kieltäytyy yhteydestä kokonaan.

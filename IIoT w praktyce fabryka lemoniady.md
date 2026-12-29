# IIoT w praktyce: fabryka lemoniady

Zostajesz jedynym inżynierem IIoT w **Kwaśnym Kombinacie**, zmyślonej fabryce lemoniady. Szef nie wie, co się dzieje na hali. Po 9 misjach będzie widział wszystko na ekranie.

## Zasady gry

- Misje rób po kolei, bo każda buduje na poprzedniej.
- Wszystko trzymaj w jednym repozytorium na GitHubie.
- Po każdej misji dopisz w README, co zrobiłeś i na czym utknąłeś.
- AI może tłumaczyć i sprawdzać. Kod, którego nie umiesz wyjaśnić, nie liczy się.

**Ekwipunek:** komputer z Linuxem (albo serwer Ubuntu), Docker, Git, Python, edytor. ESP32 przyda się dopiero na końcu i nie jest obowiązkowe.

## Co gdzie i po co

Pomiar płynie tak: **maszyna → Modbus/OPC UA → bramka → MQTT → usługa zapisu → baza → Grafana**.

| Warstwa | Technologia | Do czego służy | Misje |
| --- | --- | --- | --- |
| Maszyna | Python (symulator), później ESP32 | Produkuje pomiary i przyjmuje komendy | 2 |
| Rozmowa z maszyną | Modbus TCP, OPC UA | Odczyt wartości i sterowanie | 3, 7 |
| Bramka | Python | Tłumaczy protokoły na jeden format i buforuje | 4, 7 |
| Transport | MQTT (Mosquitto) | Rozsyła dane do odbiorców | 4 |
| Pamięć | PostgreSQL + TimescaleDB | Przechowuje historię pomiarów | 5 |
| Podgląd | Grafana | Wykresy i alarmy | 6 |
| Uruchamianie | Docker Compose | Stawia całość jedną komendą | 1 |
| Ochrona | TLS, hasła, osobne sieci | Ogranicza dostęp | 8 |
| Chmura | AWS IoT Core | Zdalny odbiór danych | 9 |

## Akt I: ożywiamy halę

### Misja 1: Klucze do fabryki (Linux, Git, Docker)

**Czym i jak:** pętla `while` i `sleep 5` w Bashu. W `Dockerfile` wystarczą `FROM`, `COPY` i `CMD`. Plik z logiem trzymaj w wolumenie, żeby przetrwał restart. Przydatne: `docker compose logs -f`.

- [x] Załóż repozytorium `kwasny-kombinat`.
- [x] Napisz skrypt Bash, który co 5 s dopisuje do pliku godzinę i “fabryka żyje”.
- [x] Zapakuj go w kontener z `Dockerfile`.
- [x] Uruchom przez `docker compose` i podejrzyj logi.

**Zaliczone, gdy:** po `docker compose up` wszystko startuje bez ręcznych poprawek.

### Misja 2: Zbiornik, który nie istnieje (Python)

**Czym i jak:** klasa `Factory` z metodą `tick()`, która co sekundę zmienia stan. Logikę trzymaj osobno od wypisywania na ekran, to ułatwi testy i Misję 3. Użyj `dataclasses`, `random`, `logging` i `pytest`.

- [ ] Napisz symulator: poziom soku w zbiorniku, temperatura silnika mieszadła, licznik butelek, pompa włącz/wyłącz.
- [ ] Pompa podnosi poziom, a rozlewanie go obniża.
- [ ] Dodaj losową awarię: silnik zaczyna się przegrzewać.
- [ ] Napisz 3 testy w `pytest`, np. że poziom nie spada poniżej zera.

**Zaliczone, gdy:** w terminalu widać, jak fabryka pracuje, a testy przechodzą.

### Misja 3: Mów po maszynowemu (Modbus TCP)

**Czym i jak:** serwer i `ModbusTcpClient` z `pymodbus`. Liczby trzymaj w holding registers, a pompę jako coil. Temperaturę 45,7 zapisuj jako 457 ze skalą 0,1. Filtr w Wiresharku: `tcp.port == 5020`, potem “Decode As” i Modbus.

- [ ] Wystaw symulator jako serwer Modbus biblioteką `pymodbus`, na porcie 5020.
- [ ] Spisz mapę rejestrów w tabelce: adres, znaczenie, jednostka, skala.
- [ ] Napisz klienta, który odczytuje wartości i włącza pompę.
- [ ] Podejrzyj ramki w Wiresharku i rozpisz jedną bajt po bajcie.

**Zaliczone, gdy:** sterujesz pompą z drugiego programu. Tip: przypnij wersję `pymodbus`, bo API zmienia się między wydaniami.

## Akt II: szef chce widzieć wykresy

### Misja 4: Poczta pneumatyczna (MQTT)

**Czym i jak:** obraz `eclipse-mosquitto` i biblioteka `paho-mqtt`. Bufor zrób najpierw jako kolejkę w pamięci, potem w SQLite, żeby przetrwał restart. Ustaw QoS 1 i usuwaj z bufora dopiero po potwierdzeniu. Duplikaty są wtedy możliwe.

- [ ] Uruchom broker Mosquitto w Dockerze.
- [ ] Napisz bramkę w Pythonie: czyta Modbus co sekundę i publikuje JSON z czasem odczytu.
- [ ] Wymyśl sensowne tematy, np. `kombinat/hala1/zbiornik/poziom`.
- [ ] Wyłącz broker na minutę. Bramka ma buforować dane i dosłać je po powrocie.

**Zaliczone, gdy:** po awarii brokera nie ginie żaden pomiar. Tip: Mosquitto 2 wymaga w konfiguracji ustawienia `listener`, żeby przyjmować połączenia spoza kontenera.

### Misja 5: Pamięć fabryki (SQL)

**Czym i jak:** obraz `timescale/timescaledb` i biblioteka `psycopg`. Zacznij od tabeli `measurements(time, device, metric, value)` i zrób z niej hypertable. Do średnich służy `time_bucket`. Unikalność po czasie, urządzeniu i metryce usunie duplikaty.

- [ ] Postaw PostgreSQL z rozszerzeniem TimescaleDB.
- [ ] Napisz usługę, która subskrybuje MQTT i zapisuje pomiary.
- [ ] Napisz zapytania: średnia temperatura co minutę, butelki na godzinę, najdłuższy postój pompy.

**Zaliczone, gdy:** odpowiadasz SQL-em na pytanie “co się działo godzinę temu?”.

### Misja 6: Wielki Ekran Szefa (Grafana)

**Czym i jak:** obraz `grafana/grafana`, źródło danych PostgreSQL. Panel czasowy dla temperatury, wskaźnik dla zbiornika. Alarm ustaw np. na temperaturę powyżej progu przez 30 s. Powiadomienie może iść na e-mail, Discorda lub Telegrama.

- [ ] Zrób dashboard: poziom zbiornika, temperatura, licznik butelek, stan pompy.
- [ ] Ustaw alarm na przegrzanie silnika, z powiadomieniem.
- [ ] Zapisz dashboard jako plik w repozytorium.

**Zaliczone, gdy:** wywołujesz awarię, a alarm sam Cię o niej informuje.

## Akt III: robi się poważnie

### Misja 7: Nowa maszyna z Niemiec (OPC UA)

**Czym i jak:** `asyncua` po obu stronach, serwer i klient. Do podglądu węzłów przyda się darmowy klient UaExpert. Wspólny format to np. JSON z polami `time`, `device`, `metric`, `value`.

- [ ] Zrób symulator etykieciarki jako serwer OPC UA biblioteką `asyncua`.
- [ ] Dodaj jej do bramki obsługę subskrypcji zmian.
- [ ] Sprowadź dane z Modbus i OPC UA do jednego formatu.

**Zaliczone, gdy:** obie maszyny widać na tym samym dashboardzie.

### Misja 8: Haker chce przepis na lemoniadę (bezpieczeństwo)

**Czym i jak:** `mosquitto_passwd` do haseł, plik ACL do uprawnień, `openssl` do certyfikatów. Sieci zdefiniuj w `docker-compose.yml`, a sekrety trzymaj w `.env` dopisanym do `.gitignore`.

- [ ] Włącz w MQTT hasła, uprawnienia do tematów i TLS.
- [ ] Rozdziel kontenery na sieć “hali” i sieć “biura”.
- [ ] Usuń hasła z kodu i historii repozytorium.
- [ ] Opisz, co da się zrobić przez Modbus bez logowania i jak to ograniczyć.

**Zaliczone, gdy:** klient bez hasła nie odczyta ani jednego pomiaru.

### Misja 9: Lemoniada w chmurze (AWS)

**Czym i jak:** AWS IoT Core przyjmuje MQTT przez TLS na porcie 8883. Regułą IoT przekaż pomiary do DynamoDB, a przegrzanie do SNS, który wyśle e-mail. Uprawnienia certyfikatu ogranicz do własnych tematów.

- [ ] Ustaw alert kosztów, zanim cokolwiek utworzysz.
- [ ] Wyślij dane z bramki do AWS IoT Core z certyfikatem.
- [ ] Zapisz je w wybranej usłudze i wywołaj powiadomienie przy przegrzaniu.
- [ ] Po testach usuń zasoby.

**Zaliczone, gdy:** narysujesz z pamięci drogę pomiaru od silnika do chmury.

## Boss: Twój własny system

Zbuduj od zera system monitoringu dla miejsca, które sam wymyślisz. Bez kopiowania kodu z misji na ślepo.

Pomysły: inteligentna szklarnia z ostrą papryką, mini browar, kociarnia z poidłami i wagą, automat do napojów.

**Wymagania**

- [ ] Co najmniej jedno prawdziwe lub symulowane urządzenie (ESP32 z czujnikiem da dodatkowy efekt).
- [ ] Droga danych: urządzenie, MQTT, baza, dashboard.
- [ ] Jeden alarm i jedna komenda wysyłana z powrotem do urządzenia.
- [ ] Odporność na brak sieci.
- [ ] Hasła i szyfrowanie.
- [ ] Testy i automatyczne uruchamianie ich na GitHubie.
- [ ] README ze schematem, instrukcją startu i 2-minutowym filmem.

**Wygrałeś, gdy:** ktoś obcy uruchomi projekt jedną komendą, a Ty w 5 minut wyjaśnisz, dlaczego tak go zbudowałeś.

## Po bossie

Wpisz projekt do CV i szukaj ofert pod hasłami: IIoT, IoT, IT/OT, integracja SCADA/MES. Aplikować możesz już po misji 6.

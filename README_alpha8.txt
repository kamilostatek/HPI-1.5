NanoHPi 1.5 alpha8 - rewizja 4 - nastawa w harmonogramie
Baza: NanoHPi_1.5_alpha8_HARMONOGRAM_SD_OPT.zip (pierwsza rewizja: alpha7 SD OPT SYSTEM)

INSTALACJA
1. Rozpakuj ZIP. Przenies install_alpha8.sh i HaierPi_1.5_alpha8.tar.gz do tego samego katalogu.
2. Lokalnie jako root: bash install_alpha8.sh HaierPi_1.5_alpha8.tar.gz
   Lub po opublikowaniu obu plikow w repozytorium HPI-1.5:
   curl -fsSL https://raw.githubusercontent.com/kamilostatek/HPI-1.5/main/install_alpha8.sh | bash
   Instalator wykonuje kopie i weryfikuje manifest SHA-256 przed wymiana plikow.
3. Opcjonalnie zachowaj rollback.sh oraz sd_audit.py. Nie sa wymagane do pracy panelu.

ZMIANY HARMONOGRAMU (PL/EN)
- Dni tygodnia pionowo, os 00:00-24:00 poziomo. Podpisy co 2 h, krok 30 min.
- Zwarta sekcja (maks. 1100 px), osobne zakladki CO i CWU.
- Tylko przedzialy czasowe w rozu: CO #f6a0c0 (kolor Pomocnika), CWU #e66a99.
  Przyciski i zaznaczenia pozostaja zgodne z niebieska stylistyka aplikacji.
- W blokach temperatura jest wyeksponowana, godziny mniejsze; bardzo krotkie
  przedzialy maja pelny opis w podpowiedzi i na liscie wybranego dnia.
  Kreska oznacza brak zmiany temperatury (nie oznacza wylaczenia obiegu).
- Klikniecie/przeciagniecie na pustej siatce lub przycisk Dodaj przedzial
  otwiera okno wyboru dnia, poczatku, konca i opcjonalnej temperatury.
  Klikniecie przedzialu umozliwia edycje lub usuniecie. Telefon: przesuwanie
  siatki w poziomie, edycja przez dotkniecie lub liste dnia.
- Kopiowanie przedzialu lub calego dnia na wybrane dni, robocze, weekend
  lub wszystkie. Nie nadpisuje innych okresow; konflikt przerywa operacje.
- Zapis dopiero po przycisku Zapisz. Niezapisane zmiany nie sa zastępowane
  przez ponowne polaczenie Socket.IO. Ochrona przed zapisem niepelnego importu.
- Dotychczasowy format schedule_ch.json / schedule_dhw.json, endpoint POST
  /scheduler, walidacja temperatur i godzin, CSRF, logika sterowania bez zmian.
  Stare harmonogramy i legacy title pozostaja obslugiwane.
- Nie zmieniano poprzednich funkcji. Wszystkie optymalizacje SD z alpha7,
  MQTT, Pomocnik, nauka domu, energia/COP/KARTER i System pozostaja bez zmian.
  W pierwszej rewizji alpha8 main.py zmienial tylko numer wersji. Patrz poprawki rewizji 2 ponizej. Brak nowych uslug i zapisow w tle.

WERYFIKACJA
- 107 plikow runtime: 99 identycznych z alpha7, 6 zmienionych, 2 nowe.
- Testy lokalne w Chromium: rzeczywisty szablon harmonogramu, Bootstrap,
  jQuery i CSS projektu w izolowanej powloce, symulowany broker/HTTP;
  walidacja POST za pomoca oryginalnego kodu Python. Testy widoku tygodnia,
  2 h / 30 min, obu kolorow, starszych danych, polnocy, temperatur, anulowania,
  nakladania, kopiowania, braku utraty niezapisanych zmian po reconnect,
  wyczyszczenia dnia, blednego importu, widoku mobilnego i EN/light.
- Kontrola skladni Python 3.9, JavaScript, Jinja i tlumaczen, manifest SHA-256,
  wykonanie izolowanego walidatora z instalatora i odrzucenie blednej sumy.
- Nie testowano na fizycznej pompie ani nie wykonywano aktualizacji NanoPi.
  Test pelnej integracji z dzialajacym panelem pozostaje po aktualizacji.

ROLLBACK
bash rollback.sh --list
bash rollback.sh
Pelny rollback przywraca stan kopii sprzed aktualizacji.

POMIAR SD
Po ustabilizowaniu pracy: python3 sd_audit.py 3600
Nie uwzgledniaj instalacji i kopii zapasowej w pomiarze.

REWIZJA 2 - POPRAWKI
- Usunieto cykliczne komunikaty INFO bez zmiany sterowania (DEBUG):
  FLimitreset bez akcji, rutynowe wpisy klasycznego Anty On-Off, powtorzone
  potwierdzenia Modbus, szczegoly statechange i diagnostyczne przeglady Pomocnika.
  Zmiany sterowania, bledy, ostrzezenia, snapshot 30 s i checkpointy wykresow
  pozostaja. Wyjatek deltacheck jest raportowany z tracebackiem.
- 21 porownan GPIO zadania CO/chlodzenia: odczyt 0/1 jako tekst lub liczba.
  Przy blednym odczycie stan zadany nie jest uznawany za potwierdzony.
- Wspolny atomowy zapis config.ini: porownanie tresci, brak zapisu identycznego
  pliku, plik tymczasowy, fsync, rename, fsync katalogu.
- Smart Anty On-Off wyklucza klasyczne Strefy mrozu i ciepla: wylacza ich
  flagi, blokuje przelaczniki i nastawy w panelu, odrzuca wlaczenie przez MQTT,
  normalizuje stara konfiguracje. Progi i tryby stref pozostaja zapisane.
  Po wylaczeniu Smart strefy nie wlaczaja sie automatycznie.
  Ochrona przeciwzamrozeniowa i funkcja mrozowa Smart bez zmian.
- Nie zmieniano formatu ani algorytmu historii Pomocnika, kompresji GZIP,
  harmonogramow, MQTT snapshot, energii/COP/KARTER ani statystyk SD.
  Wolniejsze ladowanie Pomocnika wymaga osobnego pomiaru na NanoPi.
- Testy izolowane: GPIO (16 kombinacji), zapis i awaria atomowego rename,
  normalizacja stref i MQTT, walidacja zapisu ustawien, Chromium (rzeczywisty
  HTML, jQuery i JS panelu; blokada/wylaczenie/przywrocenie dostepnosci),
  Python 3.9/Jinja/tlumaczenia. 5 zmienionych z 107 plikow runtime.
  Brak testu sprzetowego na pompie i pelnego testu instalacji na DietPi.
- Numer pozostaje 1.5 alpha8. Wymien jednoczesnie instalator i archiwum.

REWIZJA 3 - SZYBSZY POMOCNIK / KOMFORT CIEPLNY
- Pierwsze zapytanie po otwarciu Pomocnika: Komfort cieplny, 24 h.
  Rysowanie wykresu i KPI przed uruchomieniem pozostalych analiz.
- Wspoldzielenie odpowiedzi statystyk dla tego samego okresu; bez powtornego
  zapytania. Nie uruchamiamy identycznych odswiezen podczas trwajacego odczytu.
- Historia decyzji pobierana dopiero po rozwinieciu. Domyslna odpowiedz API
  i pelny eksport historii JSON pozostaja zgodne z REV2.
- Optymalizacja analizy przedzialow, bufor historycznych okien nauki domu
  w RAM (maks. dwa wpisy, weryfikacja zmian i wygasania). Biezaca pogoda,
  dopasowanie i decyzje obliczane na aktualnych danych.
- Brak zmiany formatu plikow historii, probkowania, interwalow zapisu, GZIP,
  konfiguracji, MQTT, harmonogramu i sterowania pompa. Zachowano REV2.
- Zmienione cztery z 107 plikow runtime: main.py, smart_advisor.py,
  static/advisor.js, templates/advisor.html.
- Testy syntetyczne: identyczne raporty REV2/REV3 dla 24h, 7d, 30d,
  defrostow, CWU, przerw, restartow, zmian konfiguracji; test 5760 blokow
  nauki domu i invalidacji cache; identyczny pelny eksport i domyslne API.
- Test Chromium z rzeczywistym szablonem/JS i symulowanym HTTP: pierwsze
  zapytanie komfort, render KPI i wykresu, wspoldzielenie odpowiedzi 24h,
  rozwiniecie historii, odswiezanie bez duplikatow, zgoda na sterowanie.
- Testy nie sa pomiarem wydajnosci H3 ani pelna integracja z pompa.
  Aktualny numer pozostaje 1.5 alpha8; wymien jednoczesnie instalator i archiwum.

REWIZJA 4 - NASTAWA W HARMONOGRAMIE
- Przedzial bez wymuszania temperatury wyswietla biezaca nastawę CO/CWU
  z gwiazdka; przy braku wiarygodnej wartosci pozostaje kreska.
- Nastawa dotyczy chwili odczytu, nie jest prognoza ani stalym celem
  przyszlego przedzialu. Zmiany aktualizuja etykiety przez istniejacy WebSocket.
- Krotkie przedzialy 30 min maja pionowy tekst. PL/EN, nowe wersje CSS/JS.
- Zapis harmonogramu, temperature=null, stare przedzialy i sterowanie bez zmian.
- Nie dodano zapisu na SD, nowej uslugi ani zapytan okresowych.
- Test izolowany Python + Chromium: wartosci CO/CWU, Direct, brak odczytu,
  zmiany WebSocket, zachowanie pustej temperatury przy zapisie i stalej nastawy.
- 6 zmienionych plikow runtime. Zachowano wszystkie poprawki REV3.
  Brak testu na fizycznym NanoPi. Wymien jednoczesnie instalator i archiwum.

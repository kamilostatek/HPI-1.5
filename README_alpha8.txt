NanoHPi 1.5 alpha8 - rewizja 9 - wykresy energii T1/T2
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

REWIZJA 5 - NIEBIESKI HARMONOGRAM / ETYKIETY POZIOME
- CO: jasny niebieski #94d1ff, CWU: mocniejszy niebieski #4e8afa,
  zgodnie z istniejaca paleta projektu. Czytelny kontrast tekstu.
- Usunieto gwiazdke z etykiet biezacej nastawy i legendy w PL/EN.
  Szczegoly i podpowiedz nadal rozrozniaja przedzialy bez zmiany nastawy.
- Tekst poziomy we wszystkich przedzialach. W szerokich: godziny obok
  temperatury, w krotkich: sama temperatura. Siatka nadal co 30 min,
  opisy osi co 2 h. Minimalna szerokosc siatki 920 px (poprzednio 790 px),
  na wezszych ekranach przewijanie poziome.
- Brak zmiany main.py, formatu danych, logiki harmonogramu i sterowania.
  Brak dodatkowych zapisow SD. Zachowano wszystkie poprawki REV4.
- 5 zmienionych plikow runtime. Test Chromium: bieżąca nastawa CO/CWU,
  Direct, brak odczytu, aktualizacja WebSocket, zachowanie null przy zapisie,
  poziome etykiety, brak gwiazdki, oba kolory, szerokosci 1366/1024/390 px,
  jasny i ciemny motyw. Nie przeprowadzono testu na fizycznym NanoPi.
- Numer pozostaje 1.5 alpha8. Wymien jednoczesnie instalator i archiwum.

REWIZJA 6 - SELEKTYWNY BACKUP / RESTORE
- Ustawienia -> Kopia zapasowa (ostatnia zakladka, PL/EN). Usunieto dwa
  skroty z dolnego menu uzytkownika. Stare adresy GET /backup i /restore
  przekierowuja do nowej zakladki.
- 10 grup do wyboru: ustawienia (MQTT/HA), harmonogramy, konta, wykresy,
  energia/COP, cykle, Pomocnik (baza i nauka razem), pogoda, logi Smart,
  statystyki SD. Zaznaczenie wszystkich jest domyslne. Kopia reczna
  korzysta z biezacego wyboru; kopia automatyczna z zapisanego wyboru.
- Automatyczna kopia jest domyslnie wylaczona. Po wlaczeniu i zapisaniu
  ustawien pierwsza kopia powstaje w najblizszym cyklu (jesli nie ma kopii),
  nastepne co 7 dni od poprzedniej udanej kopii. Gdy urzadzenie bylo
  wylaczone, termin jest odrabiany po starcie. Nie ma dodatkowej uslugi.
  Jedyny plik: /opt/haier/.backups/automatic.hpi. Uprawnienia 0600, katalog
  0700. Poprzedni plik jest zastepowany dopiero po utworzeniu archiwum,
  walidacji danych/CRC, fsync i atomowym rename. Blad nie usuwa starej kopii.
- Archiwum ZIP .hpi v2 z manifestem SHA-256, limit 32 MiB spakowany,
  64 MiB niespakowany; limity poszczegolnych danych. Kopia zawiera aktualne
  wykresy, energie, cykle, nauke i statystyki z RAM. Bazy SQLite kopiowane
  przez API sqlite backup, z katalogiem tymczasowym w RAM (jesli dostepny).
  Pomocnik moze wykonac jeden dodatkowy checkpoint oczekujacych pomiarow
  w trakcie kopii. Brak planowych nowych zapisow poza kopia co tydzien.
  Nie kopiujemy bibliotek, plikow programu, logow DietPi/SUPLA/Wi-Fi,
  sekretu sesji, ustawien samego backupu ani tymczasowego stanu sterowania.
- Przywracanie jest dwuetapowe: sprawdz i przygotuj plik, potem restart.
  Biezace pliki nie sa zmieniane podczas pracy sterownika. Przed kolejnym
  uruchomieniem walidowane dane sa przygotowywane, atomowo podmieniane
  i synchronizowane. Niezaznaczone/nieobecne dane pozostaja bez zmian.
  Zapis oczekujacego archiwum jest zachowywany do zakonczenia odtwarzania;
  przerwanie podczas podmiany jest odtwarzane przy kolejnym starcie.
  Przy trwalym bledzie odtwarzania uruchomienie sterownika jest wstrzymane
  dla bezpieczenstwa; patrz journalctl -u haier.service. Przed odtwarzaniem
  pobierz wlasna biezaca kopie na komputer. Nie kasuj oczekujacego pliku
  w trakcie niezakonczonej podmiany bez sprawdzenia stanu danych.
- Obslugiwane starsze ZIP .hpi i legacy 7z (wymaga 7zr oraz prlimit).
  Przywracanie konfiguracji uzupelnia brakujace klucze z aktualnej
  instalacji. Zapisany stan fizyczny last_operating_state jest pomijany;
  po starcie stan pompy jest ponownie odczytywany. Przywrocenie kont moze
  wymagac ponownego logowania. Statystyki SD sa przypisane do karty.
- Wykresy w kopii sa JSON-em, nie niezaufanym pickle. Przy odtwarzaniu
  lokalny charts.pkl powstaje wylacznie z walidowanych danych prostych.
  Bazy SQLite sa sprawdzane co do schematu i quick_check; odrzucane sa
  nieznane pliki, sciezki, linki, powtorzone wpisy, bledne sumy, przekroczenia
  limitow i niespojna generacja Pomocnika. Dostep wymaga logowania i CSRF.
- UWAGA: lokalna kopia nie chroni przed fizyczna awaria SD. Archiwum
  zawiera poufne dane (np. token HA, dane MQTT, skroty hasel), nie jest
  szyfrowane. Przechowuj kopie poza karta w bezpiecznym miejscu.
- Testy REV6: 12 testow Pythona na rzeczywistych klasach historii,
  kopie pelne/czesciowe, odtwarzanie, odrzucenie uszkodzen, SQLite WAL,
  generacja Pomocnika, zachowanie starej kopii przy bledzie, legacy ZIP
  i replay po przerwaniu. Chromium z rzeczywistym fragmentem szablonu
  i CSS/JS, symulowane HTTP: PL/EN, wybor grup, pobieranie, ustawienia
  automatyczne, przygotowanie/anulowanie i restart, token CSRF.
  Kontrola skladni Python 3.9/JS/Jinja, manifest instalatora. Nie testowano
  wykonania na fizycznym NanoPi ani starego 7z (brak 7zr w srodowisku).
- Numer pozostaje 1.5 alpha8. Podmien jednoczesnie instalator i archiwum.

REV6 - KOREKTA KOLORU KOPII ZAPASOWEJ
- Przyciski, zaznaczenia i przelacznik w zakladce Kopia zapasowa: #4e8afa.
- Poprawka wylacznie wizualna, bez zmian logiki backupu, przywracania i pozostalych ekranow.

REV6 - KOMPATYBILNOSC KONT W BACKUPIE
- Kopia reczna i automatyczna pomija rekordy users.json niezgodne z
  obecnym formatem logowania (np. tekstowe wpisy po starych wydaniach).
  Zachowuje poprawne rekordy i ich skroty bez modyfikacji pliku zrodlowego.
- Dziennik zawiera tylko liczbe pominietych rekordow, bez loginow i hasel.
  Gdy nie ma ani jednego zgodnego konta, kopia z wybranymi kontami jest
  odrzucana; poprzednia automatyczna kopia pozostaje bez zmian. Mozna
  odznaczyc konta i wykonac kopie pozostalych danych.
- Walidacja przy przywracaniu, logowanie i interfejs BLUE bez zmian.
  Przywracany users.json zastepuje aktualny plik, jak w poprzednim REV6.

REWIZJA 7 - ENERGIA KALENDARZOWA / NAUKA DOMU / JOURNALD RAM
- Karta energii: dzisiaj, ostatnie 7 i 30 dni, biezacy miesiac oraz rok
  kalendarzowy. Klikniecie naglowka/ikony kalendarza otwiera szczegoly:
  dzien -> godziny; 7/30 dni i miesiac -> dni; rok -> miesiace -> dni ->
  godziny. Przelacznik Lacznie/CO/CWU dziala takze w szczegolach.
  Energia pobrana, oddana, COP brutto, koszt i taryfy w podsumowaniach
  zachowuja dotychczasowe zasady. Szczegoly pokazuja kWh pobrane.
- Migracja lokalnego energy_history.json v1 do przyrostowej bazy
  /opt/haier/logs/energy_history.sqlite3. Zachowujemy wszystkie poprawne
  istniejace dni; stare dane godzinowe nie byly zapisywane i nie sa
  rekonstruowane. Limit historii: 800 dni kalendarzowych (dzien/godzina).
  Przyrosty sa przypisywane do lokalnej godziny ich zapisu; licznik HA
  moze przekazywac dane z opoznieniem. Powtorzona godzina przy zmianie
  czasu jest sumowana. Brak danych nie jest uzupelniany sztucznym zerem.
  Pierwszy dzien po aktualizacji moze zawierac starsza sume dzienna bez
  odpowiadajacych jej godzin. Rok/miesiac pokazuja tylko zebrane dane.
- Zapis co 5 minut tylko zmienionych rekordow, transakcje SQLite FULL,
  dodatkowy checkpoint przy zamykaniu. Nie przepisujemy calego roku na SD.
  Pierwotny plik JSON zostaje jako kopia sprzed migracji, nie jest juz
  aktualizowany przez REV7; rzeczywisty narzut SD wymaga pomiaru na NanoPi.
  Eksport CSV dzienny: 1/7/30/365/800 dni. Kopie .hpi zawieraja dzienne
  i godzinowe dane z RAM w przenosnym JSON v1 z opcjonalnym polem hours.
  Przywracanie starszych kopii dziala; przywrocenie energii usuwa aktywna
  baze dopiero po trwalym zapisie snapshotu. Reset tworzy pelna kopie,
  zeruje oba poziomy historii transakcyjnie. Przed rollback do REV6
  wykonaj kopie .hpi: rollback przywraca stan danych z chwili aktualizacji,
  starszy kod nie obsluguje nowej bazy ani historii godzinowej.
- Pasywna nauka domu: rzeczywiste A03, zgoda Smart na zmiany A03 i limit
  A03 nie stanowia juz kryterium grupowania obserwacji. Rozpoznawane sa
  stare klucze z roznych dopuszczalnych ustawien A03, pod warunkiem
  identycznej pozostalej konfiguracji. Nie kasujemy historii; nadal
  porownujemy czujniki, nastawy, zapotrzebowanie, tryb, pogode i zadana
  temperature zasilania zgodnie z dotychczasowymi zasadami. Logika
  Smart Anty On-Off (w tym A03), sterowanie pompa, termostat predykcyjny
  i zabezpieczenia aktywnego testu krzywej nie sa zmieniane.
- Journald RAM: instalator po udanym starcie NanoHPi tworzy, jesli nie
  istnieje, /etc/systemd/journald.conf.d/zz-nanohpi-volatile.conf:
  Storage=volatile, RuntimeMaxUse=16M, RuntimeMaxFileSize=2M,
  RuntimeKeepFree=16M. Restart tylko journald; w trybie odroczonym
  konfiguracja aktywuje sie przy restarcie systemu. Wlasny istniejacy plik
  o tej nazwie zostaje zachowany. Nie usuwamy starych logow na SD.
  Zmiana systemowa jest domyslnie wlaczona; HAIERPI_JOURNAL_RAM=0 przed
  uruchomieniem instalatora pomija ja (nie usuwa istniejacego pliku).
  UWAGA: nowe wpisy systemowego journala sa ulotne po restarcie; dane
  energii, Pomocnika i pozostale historie NanoHPi nadal zapisuja sie na SD.
  Rollback aplikacji nie zmienia tej niezaleznej konfiguracji systemowej.
  Aby wrocic do poprzedniego ustawienia, po sprawdzeniu zawartosci usun
  wylacznie dodany plik zz-nanohpi-volatile.conf i zrestartuj journald.
- Testy lokalne: migracja v1, transakcje, restart, 800 dni retencji,
  koszt/taryfy, rozdzielenie HA/algorytmu, CSV, reset, stare i nowe kopie,
  pasywna nauka na rzeczywistej historii (147+4 bloki), weryfikacja
  interakcji Chromium PL/EN na renderowanym szablonie z symulowanym API,
  konfiguracja journald w izolowanym katalogu i kontrola manifestu.
  Nie testowano pracy UART/GPIO, prawdziwego journald ani pomiaru SD na
  fizycznym NanoPi. Algorytmy mocy i COP bez zmian.
- Numer pozostaje 1.5 alpha8. Podmien jednoczesnie instalator i archiwum.

REV8 - CIAGLOSC NAUKI I PODGLAD DECYZJI SMART
Baza: NanoHPi_1.5_alpha8_REV7_ENERGY_HOME_JOURNAL_RAM.zip
- Zakonczone obserwacje termostatu i dane krzywej: zmiana zgody na A03
  lub jej limitu nie rozdziela juz porownywalnych historycznych danych.
  Rozpoznajemy wylacznie historyczne klucze z identyczna pozostala
  konfiguracja, bez zmiany zawartosci plikow historii, bez migracji i resetu.
  Nadal rozrozniamy czujniki, zadana temperature, histereze, pogode,
  identyfikatory zaakceptowanych korekt i pozostale nastawy. Dla krzywej
  wymagana jest identyczna rzeczywista A03 oraz metoda/stan proby. Stare
  zdarzenia termostatu nie maja osobnego klucza rzeczywistej A03.
- Podczas trwajacej obserwacji, wznowienia po restarcie i aktywnej proby
  krzywej nadal obowiazuja dotychczasowe scisle klucze i zabezpieczenia.
  Zmiana konfiguracji moze przerwac biezaca probe, ale nie ukrywa
  wczesniejszych ukonczonych obserwacji. Okres blokady powtornej proby
  obejmuje rowniez rownowazne klucze ustawien A03. Historia ustawien
  nadal pokazuje rzeczywiste zmiany opcji. Brak danych nie jest uzupelniany.
- Podglad Smart: rzeczywisty stan odszraniania / powrotu do CO / stabilizacji
  z odliczaniem; poza tym neutralny status oczekiwania, obserwacji, pauzy
  lub braku aktualnych danych. Informacja o zakonczeniu po potwierdzonym
  powrocie. Odczyt stanu z RAM co 5 s i historii co 15 s, tylko przy
  widocznym otwartym podgladzie; zmiana zakladki lub ukrycie strony
  zatrzymuje odpytywanie. Nie wywolujemy dodatkowych odczytow UART/GPIO.
- Grupowanie sasiadujacych identycznych spokojnych decyzji w podgladzie
  (liczba powtorzen, najstarszy i najnowszy czas); potwierdzenia, polecenia,
  bledy, anulowania i zmiany warunkow pozostaja oddzielne. Pelny eksport
  logow i zapis na SD bez zmian. Nowe elementy interfejsu PL/EN; tresc
  historycznych komunikatow Smart zachowuje dotychczasowy jezyk.
- Test na przekazanej kopii historii: 0 -> 3 obserwacje ON w 0..2 C,
  przy zachowaniu 0 OFF; raport 7d odzyskuje odpowiednio 28.12 h (-4..-2),
  33.64 h (-2..0) i 14.91 h (0..2). Testy rozdzielenia odmiennych nastaw,
  realnej A03, czujnika, temperatury, wieku pomiaru, proby krzywej,
  zachowania historii ustawien i rozdzielenia cache. Testy fragmentu UI
  w Chromium (rzeczywiste logi, symulowane odpowiedzi API, PL/EN),
  test izolowanego handlera API i skladni/manifestu. Nie testowano
  polaczenia z fizyczna pompa ani instalacji na rzeczywistym DietPi.
- Smart Anti On-Off (w tym A03), energia/COP, backup, journald w RAM
  i numer wyswietlany 1.5 alpha8 pozostaja jak w REV7.
  Podmien jednoczesnie instalator i archiwum. Bez resetowania nauki.

REV9 - PIONOWE WYKRESY ENERGII I PODZIAL T1/T2
Baza: NanoHPi_1.5_alpha8_REV8_ADVISOR_SMART_DECISIONS.zip.
- Dzisiaj: 24 godziny; 7/30 dni i miesiac: dni; rok: 12 miesiecy.
  Pionowe slupki skumulowane. T1 niebieska (#4e8afa), T2 zielona,
  nieprzypisane szare (tylko gdy wystepuja). Przy pojedynczej taryfie
  niebieski slupek oznacza calkowite zuzycie. Kreska oznacza brak
  danych, przyszle okresy sa puste. Dotknij/kliknij slupek, aby zobaczyc
  dokladna wartosc; na komputerze dziala tez podglad myszka przed wyborem.
  Po wyborze dnia/miesiaca przycisk prowadzi do godzin/dni; nawigacja
  i powrot, tryby Lacznie/CO/CWU, PL/EN i jasny/ciemny pozostaja.
- Podzial T1/T2 w dniach/miesiacach korzysta z istniejacych sum. REV8
  nie zapisywal rozbicia godzinowego: stare godziny pozostaja szare,
  takze gdy doba ma rozbicie. Nie odtwarzamy historycznych taryf na
  podstawie obecnych godzin. Nowe przyrosty godzinowe wykorzystuja
  ten sam istniejacy podzial co suma dobowa (HA moze raportowac z
  opoznieniem); nowy rekord godzinowy zawiera opcjonalne pola T1/T2.
  Podzial CO/CWU i HA/algorytm jest zachowany. Suma kosztow, moc, COP,
  rozliczanie taryf, zapis dobowy i okres checkpointu 300 s bez zmian.
  Format SQLite (v1), tabele, retencja 800 dni i przenosna kopia JSON v1
  bez migracji. Rekordy godzinowe beda nieco wieksze, bez dodatkowych
  cykli zapisu. Rzeczywisty narzut SD wymaga pomiaru na urzadzeniu.
- Bez dodatkowych bibliotek/CDN i bez dodatkowego odpytywania API.
  Zmieniono tylko 3 istniejace pliki runtime i dodano 2 (CSS/JS).
  main.py, smart_advisor.py, Smart Anty On-Off, zapis historii Pomocnika,
  backup, journald i logika pompy pozostaja bajtowo identyczne z REV8.
- Test lokalny: stare i nowe rekordy, odczyt bez zapisu, sumy T1/T2
  i brak przypisania, CO/CWU, oba zrodla, pojedyncza taryfa, 5 okresow,
  zapis i ponowne otwarcie SQLite, walidacja kopii, sciezki observe/HA.
  Test Chromium na wyrenderowanym rzeczywistym szablonie i danych
  z testowej bazy (symulowane odpowiedzi HTTP): 320, 390, 768, 1280 px,
  PL/EN, oba motywy, rok -> miesiac -> godziny -> wstecz, dotyk,
  przejscie Lacznie/CO, utrzymanie wybranego slupka i jedna taryfa.
  Instalator: kontrola manifestu, skladni i sum archiwum. Bez testu
  fizycznego NanoPi/UART/GPIO ani rzeczywistej aktualizacji DietPi.
- Podmien razem install_alpha8.sh i HaierPi_1.5_alpha8.tar.gz. Numer
  widoczny w panelu nadal 1.5 alpha8. Przed aktualizacja/rollbackiem
  warto zrobic .hpi. Starszy REV8 nie przechowuje nowych godzinowych
  pol taryfowych; rollback przywraca stan z kopii sprzed aktualizacji.

REV10 - SMART ANTY ON-OFF: OPCJONALNY FLIMIT, A03 TYLKO W SERWISIE
Baza: NanoHPi_1.5_alpha8_REV9_ENERGY_T1_T2.zip.
- Nowa opcja smart_anti_onoff_use_flimit (domyslnie 1). ON: zachowana
  drabina Quiet+FLimit, Turbo+FLimit, Quiet, Eco, Turbo. OFF: Quiet,
  Eco, Turbo; zwykle zmiany trybu nie zapisuja wyjscia CN23.
- Przy wylaczeniu opcji z aktywnym FLimit, bezpieczne zwolnienie odbywa
  sie przez potwierdzony preset Quiet, po swiezych pomiarach CO i normalnym
  potwierdzeniu czasowym. Wstrzymane przy ryzyku taktowania, nadwyzce wody,
  progu OFF termostatu, CWU, defroscie, braku pomiarow lub ochronach.
  W czasie oczekiwania kafelek pokazuje rzeczywisty stan, bez falszywego
  podswietlenia trybu. Fabryczne zabezpieczenia i priorytety CWU bez zmian.
- Usuniete automatyczne komendy A03, przywracanie starego stanu A03,
  opcje A03 w konfiguracji i wyswietlanie decyzji kompensacji. Nie ma
  automatycznego zerowania wartosci A03 po aktualizacji. Sprawdz recznie
  jej aktualna wartosc w zakladce Serwis, szczegolnie jesli stary Smart
  wczesniej ja zmienial. Dzienniki archiwalne zachowane do eksportu i rollbacku.
- Zapis A03 tylko z panelu Serwis; stare polecenie MQTT A03 nie jest
  wykonywane, a encja zapisu HA jest wycofywana podczas discovery.
  Tematy odczytu diagnostycznego i kompensacja CWU (A0d) bez zmian.
- Pomocnik zachowuje pasywny odczyt recznej nastawy A03 dla tozsamosci
  pomiarow krzywej. Nie przepisujemy ani nie kasujemy historii; przy
  zmianie polityki na trzy stopnie nie mieszamy roznych warunkow nauki.
  Biezaca proba krzywej moze wymagac ponownej walidacji po aktualizacji.
- Zachowane wykresy T1/T2 z REV9, pliki energii, baz, stanu pomocnika,
  backup, okresy zapisu i odczyty czujnikow. smart_advisor.py bez zmian.
- Testy lokalne: drabiny 5/3 stopnie, redukcje i wzrost mocy, zwalnianie
  ograniczenia i blokady ochronne, zapis decyzji, migracja konfiguracji
  (REV9, REV10, stara symulacja, nowe ustawienia), Python 3.9/JS/Jinja,
  kafelek 320/390/768/1280 px oraz manifest instalatora. Nie testowano
  na fizycznej pompie. Przed aktualizacja zakoncz rozpoczetą diagnostyke
  SD i wykonaj kopie; instalator zachowuje standardowe mechanizmy rollback.

REV11 - PRZYWROCENIE SERWISOWEGO MQTT A03 I HOME ASSISTANT
Baza: NanoHPi_1.5_alpha8_REV10_SMART_OPTIONAL_FLIMIT.zip.
- Przywrocono niezalezna regulacje A03 przez dotychczasowy temat
  /service/temp_compenstations/ch/set oraz potwierdzanie nastawy
  /service/temp_compenstations/ch/set/state. Zachowano oryginalna pisownie.
- Przywrocono HA Discovery encji HaierPi_TempCompSet z tym samym ID,
  tematem i zakresem -15..15 C, krok 0,5 C. Bledne/nieskonczone
  wartosci MQTT sa odrzucane, aby nie zmieniac przypadkowo nastawy.
- Smart nadal nie zapisuje ani nie przywraca A03. Reczna regulacja
  Serwis i pasywny odczyt pomocnika bez zmian.
- Jedyny zmieniony plik runtime: main.py. Pozostale 110 plikow
  identyczne z REV10. Test callbacku MQTT i discovery z symulowanym
  brokerem i zapisem rejestru, kontrola manifestu i skladni.
  Nie testowano z fizyczna pompa ani rzeczywistym brokerem/HA.
- Podmien razem install_alpha8.sh i HaierPi_1.5_alpha8.tar.gz.

REV12 - DOMYSLNE PROGI KARTERU
- TAO: 6 / 6,5 C zamiast 8 / 9 C. Zapisane nastawy bez zmian.
- Zmieniono tez domyslny prog funkcji samodzielnej i podpowiedzi WWW.
- Pozostale algorytmy i nastawy bez zmian.
- Podmien razem install_alpha8.sh i HaierPi_1.5_alpha8.tar.gz.

REV13: DC default for missing settings; existing choices preserved. Removed cycles heading info icon. Advisor history shows rejected observation starts and reasons; learning criteria unchanged.

REV14 - CO learning: verified DHW preserves CO-off dwell and observation; deferred CO start during DHW. Control gates unchanged. Existing evidence retained.

REV15 - Energy chart tooltips; hover, touch, keyboard; no energy calculation changes.

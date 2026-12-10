NanoHPi 1.5 alpha6 – wersja diagnostyczna Modbus (na bazie alpha5)

INSTALACJA
Rozpakuj ZIP. Na NanoHPi umieść install_alpha6.sh i HaierPi_1.5_alpha6.tar.gz w tym samym katalogu. Z katalogu z plikami, jako root:
  bash install_alpha6.sh ./HaierPi_1.5_alpha6.tar.gz
Instalator sprawdza manifest i SHA-256, tworzy kopię poprzedniej instalacji.
Pliki przygotowane do lokalnej instalacji; wydanie nie zostało opublikowane na GitHub.

USTAWIENIA > SYSTEM > Logowanie ramek Modbus
  Wyłączone (domyślnie)
  Polecenia NanoHPi – decyzja zapisu, próby, rejestry, odpowiedź, odczyt kontrolny
  NanoHPi + nasłuch magistrali – jak wyżej + wykryte obce/pasywne zapisy Modbus RTU (adres 17)
Wybierz tryb, kliknij Zapisz. Nie trzeba zmieniać głównego poziomu logowania.
Przed testem wpisz opis np. Pilot – A0d +2°C i kliknij Oznacz test. Wykonaj pojedynczą zmianę, odczekaj na odczyt kontrolny i oznacz kolejny test.
Po testach kliknij Eksport logów Modbus, a potem wyłącz logowanie i zapisz ustawienia.

ZAPIS
/opt/haier/logs/modbus/modbus.jsonl i maksymalnie trzy rotacje po ok. 1 MiB.
Eksport JSONL zawiera wszystkie dostępne rotacje, czas, identyfikatory transakcji, rejestry HEX, kody operacji A/B, CRC pasywnych ramek i znaczniki testów.
expected_rtu dla poleceń NanoHPi jest rekonstrukcją z argumentów pymodbus, nie fizycznym przechwyceniem TX. raw w pasywnym nasłuchu to rzeczywiście odebrane bajty po weryfikacji CRC.
source=passive_bus nie jest pewną identyfikacją nadawcy. Jeśli widoczne są tylko odpowiedzi pompy, pilot nie może zostać zidentyfikowany na podstawie samych odczytów.
Podczas aktywnej transmisji NanoHPi występuje przerwa w pasywnym nasłuchu. Log odnotowuje takie przerwy oraz przepełnienia kolejki. Nie zapisuje całego ciągłego ruchu, tylko istotne zdarzenia. Adres odpowiedzi odczytu może być wywnioskowany z długości, gdy nie widziano zapytania.
Logowanie nie zmienia biblioteki PyHaier, logiki sterowania ani kryteriów sukcesu zapisu. target_field_match ma charakter diagnostyczny, a legacy_accept odzwierciedla dotychczasowe kryteria. Testy wykonano na sztucznych ramkach, nie na fizycznej pompie. Korzystaj z dotychczasowych zabezpieczeń trybu serwisowego, nie wymuszaj stanów nieprzewidzianych przez producenta.

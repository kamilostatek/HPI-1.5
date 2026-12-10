# PyHaier – NanoHPi 1.5 alpha5

[Polski](#polski) · [English](#english)

Python library for decoding Haier heat pump registers and building Modbus RTU write payloads. Adapted for NanoHPi 1.5 alpha5 and verified against captures from the original Haier controller.

---

## Polski

### 1. Przeznaczenie

PyHaier to biblioteka funkcji Python służąca do odczytu parametrów i przygotowywania poleceń dla pomp ciepła Haier. Wariant wykorzystywany przez NanoHPi został rozszerzony na podstawie analizy komunikacji oryginalnego pilota oraz testów wykonanych na rzeczywistej pompie.

Biblioteka operuje na listach 16-bitowych rejestrów Modbus. Nie otwiera samodzielnie portu RS485, nie wysyła poleceń i nie steruje GPIO. Transport Modbus RTU, synchronizacja komunikacji, ponawianie zapisów, zapamiętywanie nastaw i zabezpieczenia serwisowe należą do aplikacji nadrzędnej, np. NanoHPi.

### 2. Bloki rejestrów

Adresy w tabelach są adresami przesyłanymi w protokole (bez dodatkowego przesunięcia o jeden). `R101` oznacza adres 101 dziesiętnie, czyli `0x0065`.

| Blok | Adres HEX | Liczba rejestrów | Przeznaczenie |
|---|---|---:|---|
| R101–R106 | `0x0065` | 6 | Stan, tryby Heat/Cool/Tank, nastawy i kompensacje CO/CWU, limit CWU |
| R141–R156 | `0x008D` | 16 | Aktywny obieg, temperatury, stany pompki i grzałki, błędy |
| R201 | `0x00C9` | 1 | Eco/Quiet/Turbo |
| R241–R262 | `0x00F1` | 22 | Parametry sprężarki, wentylatorów, EEV, temperatury i ciśnienia |

W przechwyconej komunikacji zastosowano adres urządzenia `0x11` (17), funkcję `0x03` (Read Holding Registers) i funkcję `0x10` (Write Multiple Registers). Parametry łącza i adres urządzenia należy dostosować do instalacji.

### 3. Budowa bloku R101–R106

| Rejestr | HEX | Starszy bajt (High) | Młodszy bajt (Low) |
|---|---|---|---|
| R101 | `0x65` | Kod operacji A | Flagi stanu i żądań |
| R102 | `0x66` | CH_Set – nastawa CO/grzania lub chłodzenia | CH_Comp – kompensacja CO (A03) |
| R103 | `0x67` | Nieustalony | Nieustalony |
| R104 | `0x68` | Zerowany podczas zapisu | Zachowywane bity 0–3; znaczenie nieustalone |
| R105 | `0x69` | Kod operacji B | DHW_Max – maks. temperatura CWU (A0B) |
| R106 | `0x6A` | DHW_Set – nastawa CWU (A0C) | DHW_Comp – kompensacja CWU (A0D) |

#### Kody operacji A i B

| Operacja | Kod A (R101 High) | Kod B (R105 High) | Funkcja PyHaier |
|---|---:|---:|---|
| A00 – System ON/OFF | `0x01` | `0x00` | `SetState()` |
| A01 – Heat/Cool/Tank | `0x86` | `0x00` | `SetState()` z nastawą aktywnego trybu |
| A02 – Temperatura CO | `0x04` | `0x00` | `SetCHTemp()` |
| A03 – Kompensacja CO | `0x08` | `0x00` | `SetTempCompensation()` |
| A04 – Grzałka serwisowa | `0x10` | `0x00` | `SetHeater()` |
| A05 – Pompa obiegowa serwisowa | `0x20` | `0x00` | `SetPump()` |
| A0B – Maksymalna temperatura CWU | `0x00` | `0x01` | `SetDHWMax()` |
| A0C – Temperatura zadana CWU | `0x00` | `0x02` | `SetDHWTemp()` |
| A0D – Kompensacja CWU | `0x00` | `0x04` | `SetDHWCompensation()` |

Kody operacji są umieszczane w starszych bajtach odpowiednich rejestrów. Nie są to kody funkcji Modbus. Nieużywana grupa otrzymuje kod `0x00`. Biblioteka nie obsługuje jednoczesnego zapisu dwóch grup ani dowolnego łączenia kodów operacji.

#### Flagi stanu R101 Low

| Bit | Maska | Znaczenie |
|---:|---|---|
| 0 | `0x01` | System ON/OFF |
| 1 | `0x02` | Cool |
| 2 | `0x04` | Heat |
| 3 | `0x08` | Żądanie pracy grzałki |
| 4 | `0x10` | Nieustalony |
| 5 | `0x20` | Żądanie pracy pompy obiegowej |
| 6 | `0x40` | Nieustalony |
| 7 | `0x80` | Tank / CWU |

Typowe wartości bitów trybu przy włączonym systemie (bez dodatkowych flag): `0x05` Heat, `0x03` Cool, `0x87` Tank, `0x85` Heat+Tank, `0x83` Cool+Tank. W trybie Tank jednocześnie ustawione są bity Heat i Cool; nie oznacza to pracy obu obiegów. ON/OFF zmienia wyłącznie bit 0, a zmiana trybu zachowuje pozostałe flagi poza maską `0x87`.

#### Przeliczniki

| Parametr | Dekodowanie wartości bajtu `raw` | Kodowanie |
|---|---|---|
| CH_Set | `raw / 2` °C | `round(temp * 2)` |
| DHW_Set (A0C) | `raw / 2` °C | `round(temp * 2)` |
| DHW_Max (A0B) | `raw / 2` °C | `temp * 2` |
| CH_Comp (A03) | `(raw - 30) / 2` °C | `30 + round(comp * 2)` |
| DHW_Comp (A0D) | `(raw - 30) / 2` °C | `30 + round(comp * 2)` |

Przykłady: `0x3C` = 30°C, `0x54` = 42°C, `0x63` = 49,5°C, `0x1E` = kompensacja 0°C, `0x20` = kompensacja +1°C.

**Uwaga dotycząca API kompensacji:** dla zgodności ze starszym kodem `int` oznacza liczbę kroków po 0,5°C, natomiast `float` oznacza stopnie Celsjusza. Przekazuj np. `2.0`, aby ustawić +2°C. Wartość `2` oznacza +1°C. Funkcja CWU ogranicza kompensację do ±15°C; ograniczenia aplikacji nadrzędnej i modelu pompy mogą być inne. `SetDHWMax()` przyjmuje wartości 30–75°C z krokiem 0,5°C; to zakres walidacji biblioteki, nie uniwersalny dopuszczalny zakres urządzenia.

### 4. Budowanie i potwierdzanie ramek

Wspólna funkcja `build_frame()` w module `frames.py`:

1. Sprawdza poprawność sześciu rejestrów i tworzy kopię aktualnego odczytu.
2. Zastępuje starsze bajty R101 oraz R105 kodami operacji A/B (domyślnie oba `0x00`). Nie kopiuje odebranych wartości sterujących, np. `0xDD`.
3. Maskuje R104 przez `0x000F`, zgodnie z zachowaniem zaobserwowanym w ramkach pilota.
4. Funkcja `Set...()` zmienia tylko dane powiązane z daną operacją.
5. Tuż przed zapisem aplikacja może wywołać `rebase_frame()` na najnowszym odczycie, aby nie nadpisać pozostałych danych nieaktualną kopią.
6. Po zapisie należy wykonać odczyt zwrotny i użyć `matches_readback()`. Porównywane są wyłącznie pola wskazane przez `operation_fields()`, nie całe ramki TX i RX.

| Operacja | Pole sprawdzane po zapisie |
|---|---|
| ON/OFF | R101 `& 0x0001` |
| Heat/Cool/Tank | R101 `& 0x0087` oraz R102 `& 0xFF00` |
| Temperatura CO / kompensacja CO | R102 `& 0xFF00` / `& 0x00FF` |
| Grzałka / pompa obiegowa | R101 `& 0x0008` / `& 0x0020` |
| DHW_Max | R105 `& 0x00FF` |
| DHW_Set / DHW_Comp | R106 `& 0xFF00` / `& 0x00FF` |
| Eco/Quiet/Turbo | R201 – wartość 0, 1 albo 2 |

Potwierdzenie żądanej wartości jest czym innym niż odpowiedź Modbus na zapis. Odpowiedź `0x10` potwierdza obsługę żądania na poziomie protokołu, nie dowodzi fizycznego uruchomienia urządzenia. Jeśli odczyt już zawiera żądaną wartość, NanoHPi może pominąć zbędny zapis.

#### Przykład – kompensacja CWU +0,5°C

Rzeczywista ramka z pilota przechwycona 10.12.2026:

```text
          R101 R102 R103 R104 R105 R106
Odczyt:   DD05 421E 0000 DD01 DD64 541E
Zapis:    0005 421E 0000 0001 0464 541F
```

Pełna ramka Modbus RTU (HEX):

```text
11 10 00 65 00 06 0C 00 05 42 1E 00 00 00 01 04 64 54 1F 14 3A
```

| Pole | Wartość |
|---|---|
| Adres urządzenia | `11` |
| Funkcja Modbus | `10` |
| Adres początkowy | `00 65` |
| Liczba rejestrów | `00 06` |
| Liczba bajtów danych | `0C` |
| Dane | `00 05 42 1E 00 00 00 01 04 64 54 1F` |
| CRC16 Modbus (Low, High) | `14 3A` |

Kod A = `00`, kod B = `04`, nowa kompensacja = `(0x1F - 30) / 2 = +0,5°C`. CRC generuje warstwa transportu, nie PyHaier.

#### Przykład – A0B oraz A0C

Dwa kolejne zapisy przechwycone z pilota:

```text
A0B: 50 → 49,5°C   0005 3C1E 0000 0001 0163 541E
A0C: 42 → 43°C     0005 3C1E 0000 0001 0263 561E
```

Zwykła nastawa CWU i jej maksymalny limit to dwa oddzielne parametry.

#### Przykład użycia Python (bez połączenia z pompą)

Umieść katalog `PyHaier/` w ścieżce importowania Pythona:

```python
import PyHaier as hp

rx = [0xDD05, 0x421E, 0x0000, 0xDD01, 0xDD64, 0x541E]

print(hp.GetDHWMax(rx))  # 50.0
print(hp.GetDHWTemp(rx))  # 42.0

frame = hp.SetDHWCompensation(rx, 0.5)
assert hp.valid_words(frame, 6)
print(' '.join(f'{word:04X}' for word in frame))
# 0005 421E 0000 0001 0464 541F

# Przykładowy odczyt po przyjęciu polecenia przez pompę:
readback = [0xDD05, 0x421E, 0x0000, 0xDD01, 0xDD64, 0x541F]
assert hp.matches_readback(frame, readback)
```

Sprawdzaj typ i długość wyniku przed przekazaniem go do transportu. Funkcje zachowują historyczne API i przy błędach mogą zwracać m.in. `'ERROR'`, `-1`, `None` lub komunikat o niewłaściwej długości danych.

### 5. Tryby pracy oraz odczyty diagnostyczne

Przy zmianie Heat/Cool pilot wysyła kod `0x86` razem z nastawą temperatury wybranego trybu. `SetState(current, 'C', 20.0)` pozwala przekazać tę wartość w tej samej ramce. Samo PyHaier nie zapamiętuje nastaw: NanoHPi prowadzi osobne banki Heat i Cool i przekazuje odpowiednią temperaturę. Jeśli bank nie został jeszcze odczytany, aplikacja stosuje wartości początkowe 30°C (Heat) i 20°C (Cool). W aktualnej implementacji zapis banków do pliku następuje przy zmianie banku.

Wydajność Eco/Quiet/Turbo jest obsługiwana niezależnie przez R201:

| Tryb | Zapis (TX) | Odczyt (RX) |
|---|---|---|
| Eco | `0x0100` | `0x0000` |
| Quiet | `0x0101` | `0x0001` |
| Turbo | `0x0102` | `0x0002` |

`SetMode('quiet')` zwraca `[0x0101]`.

Wybrane odczyty diagnostyczne:

| Funkcja | Rejestr / blok | Wynik |
|---|---|---|
| `Get3way()` | R141, maska `0x0600` | `0x0200`/`0x0400`: CH; `0x0600`: DHW; `0x0000`: brak wskazania |
| `GetPump()` / `GetHeater()` | R144, maski `0x0200` / `0x0100` | Raportowany stan pracy ON/OFF |
| `GetCompInfo()` | R241 | `[fset, fact, current, voltage, module_temp]` |
| `GetTwiTwo()`, `GetThiTho()` | R141 | Pary temperatur |
| `GetTdTs()`, `GetTao()`, `GetTdef()` | R241 | Temperatury układu chłodniczego |
| `GetPdPs()`, `GetTSatPd()`, `GetTSatPs()` | R241 | Ciśnienia zadane/rzeczywiste i temperatury nasycenia |
| `GetFanRpm()`, `GetEEVLevel()` | R241 | Obroty wentylatorów (skala eksperymentalna) i poziom otwarcia EEV |

Częstotliwość zadana sprężarki: R244 High, `GetCompInfo()[0]`. Częstotliwość rzeczywista: R243 Low, `GetCompInfo()[1]`. Obie w Hz bez dodatkowego przelicznika.

Odczyt `Get3way()` opisuje **aktywny obieg**, a nie potwierdzone położenie fizyczne siłownika zaworu. R144 informuje o raportowanym stanie pracy, nie stanowi niezależnego pomiaru przepływu. Przy teście grzałki aplikacja musi zachować właściwą sekwencję pompa → grzałka, a przy kończeniu grzałka OFF → potwierdzenie OFF → zwolnienie wymuszenia pompki. Fabryczne zabezpieczenia muszą pozostać aktywne. Nie zmieniaj limitów CWU poza dopuszczalnym zakresem pompy i zasobnika.

### 6. Status projektu i dalsza weryfikacja

- Kody operacji A/B zostały porównane z przechwyconymi zapisami oryginalnego pilota. Użytkownik potwierdził działanie ON/OFF, zmiany trybów, Eco/Quiet/Turbo, obu kompensacji, testu grzałki/pompki oraz A0B na fizycznej pompie.
- Rozdzielenie temperatur Heat/Cool wymaga jeszcze końcowego testu na urządzeniu, również po restarcie.
- Znaczenie R103, części bitów R104 i wartości starszych bajtów odczytu (np. `DD` zamiast `FF`) nie jest w pełni rozpoznane.
- Temperatura oleju B59 oraz liczniki czasu pracy B5D/B5E nie są jeszcze zweryfikowane. R150 jest kandydatem na licznik pracy sprężarki, lecz nie należy traktować tego jako potwierdzonego dekodowania.
- Nie wszystkie starsze dekodery są zweryfikowane w całym zakresie wartości: np. `GetCHTemp()` i `GetDHWTemp()` używają wycinania tekstu HEX zamiast bezpośredniego przesunięcia bitów, a przelicznik wentylatorów jest eksperymentalny. Wzory w tabelach opisują mapę protokołu; nie są gwarancją dla każdego modelu i firmware.

Dokumentacja opisuje implementację NanoHPi 1.5 alpha5 i obserwacje z testów, nie jest oficjalną specyfikacją producenta. Zachowaj oryginalne informacje o autorstwie i licencji PyHaier. W części dekoderów zachowano podziękowania dla Daniela Mentela. Przed redystrybucją sprawdź warunki licencji projektu źródłowego.

---

## English

### 1. Purpose

PyHaier is a Python library for decoding Haier heat pump parameters and preparing control commands. The NanoHPi variant has been extended using captures from the original Haier wired controller and tests on a real heat pump.

The library works with lists of 16-bit Modbus registers. It does not open an RS485 port, send commands or control GPIO by itself. Modbus RTU transport, bus synchronization, write retries, persistent setpoints and service safety logic are responsibilities of the host application, such as NanoHPi.

### 2. Register blocks

Addresses below are the addresses transmitted on the wire (no additional one-based offset). `R101` means decimal address 101, or `0x0065`.

| Block | HEX address | Register count | Purpose |
|---|---|---:|---|
| R101–R106 | `0x0065` | 6 | System state, Heat/Cool/Tank, CH/DHW setpoints and compensation, DHW limit |
| R141–R156 | `0x008D` | 16 | Active circuit, temperatures, circulation pump/heater status, errors |
| R201 | `0x00C9` | 1 | Eco/Quiet/Turbo |
| R241–R262 | `0x00F1` | 22 | Compressor, fans, EEV, temperatures and pressures |

Captured traffic used device address `0x11` (17), function `0x03` (Read Holding Registers) and function `0x10` (Write Multiple Registers). Serial settings and the device address must match the installation.

### 3. R101–R106 block layout

| Register | HEX | High byte | Low byte |
|---|---|---|---|
| R101 | `0x65` | Operation code A | State and request flags |
| R102 | `0x66` | CH_Set – heating or cooling water setpoint | CH_Comp – CH compensation (A03) |
| R103 | `0x67` | Unknown | Unknown |
| R104 | `0x68` | Cleared on write | Bits 0–3 preserved; meaning unknown |
| R105 | `0x69` | Operation code B | DHW_Max – maximum DHW temperature (A0B) |
| R106 | `0x6A` | DHW_Set – DHW setpoint (A0C) | DHW_Comp – DHW compensation (A0D) |

#### Operation codes A and B

| Operation | Code A (R101 High) | Code B (R105 High) | PyHaier function |
|---|---:|---:|---|
| A00 – System ON/OFF | `0x01` | `0x00` | `SetState()` |
| A01 – Heat/Cool/Tank | `0x86` | `0x00` | `SetState()` with active-mode setpoint |
| A02 – CH setpoint | `0x04` | `0x00` | `SetCHTemp()` |
| A03 – CH compensation | `0x08` | `0x00` | `SetTempCompensation()` |
| A04 – Service heater | `0x10` | `0x00` | `SetHeater()` |
| A05 – Service circulation pump | `0x20` | `0x00` | `SetPump()` |
| A0B – Maximum DHW temperature | `0x00` | `0x01` | `SetDHWMax()` |
| A0C – DHW setpoint | `0x00` | `0x02` | `SetDHWTemp()` |
| A0D – DHW compensation | `0x00` | `0x04` | `SetDHWCompensation()` |

Operation codes occupy the high bytes of the respective registers. They are not Modbus function codes. The unused group receives code `0x00`. The library does not support combined A/B operations or arbitrary combinations of operation codes.

#### R101 Low state flags

| Bit | Mask | Meaning |
|---:|---|---|
| 0 | `0x01` | System ON/OFF |
| 1 | `0x02` | Cool |
| 2 | `0x04` | Heat |
| 3 | `0x08` | Heater request |
| 4 | `0x10` | Unknown |
| 5 | `0x20` | Circulation pump request |
| 6 | `0x40` | Unknown |
| 7 | `0x80` | Tank / DHW |

Typical mode values with the system ON and no extra flags: `0x05` Heat, `0x03` Cool, `0x87` Tank, `0x85` Heat+Tank, `0x83` Cool+Tank. Tank-only sets both Heat and Cool bits; this does not mean that both circuits operate simultaneously. ON/OFF changes bit 0 only, while mode changes preserve flags outside mask `0x87`.

#### Value encoding

| Parameter | Decode byte `raw` | Encode |
|---|---|---|
| CH_Set | `raw / 2` °C | `round(temp * 2)` |
| DHW_Set (A0C) | `raw / 2` °C | `round(temp * 2)` |
| DHW_Max (A0B) | `raw / 2` °C | `temp * 2` |
| CH_Comp (A03) | `(raw - 30) / 2` °C | `30 + round(comp * 2)` |
| DHW_Comp (A0D) | `(raw - 30) / 2` °C | `30 + round(comp * 2)` |

Examples: `0x3C` = 30°C, `0x54` = 42°C, `0x63` = 49.5°C, `0x1E` = 0°C compensation, `0x20` = +1°C compensation.

**Compensation API caveat:** for legacy compatibility, an `int` represents half-degree steps, while a `float` represents degrees Celsius. Pass `2.0` to request +2°C; passing `2` requests +1°C. DHW compensation is clamped to ±15°C; host and model limits may differ. `SetDHWMax()` accepts 30–75°C in 0.5°C steps. This is the library's validation range, not a universal equipment operating limit.

### 4. Frame construction and confirmation

The shared `build_frame()` helper in `frames.py`:

1. Validates the six registers and copies the current readout.
2. Replaces the high bytes of R101 and R105 with operation codes A/B (both default to `0x00`). Received marker values, such as `0xDD`, are not echoed as operation codes.
3. Masks R104 with `0x000F`, matching the observed controller writes.
4. The selected `Set...()` function changes only the relevant data fields.
5. Immediately before transmission, the host may use `rebase_frame()` with a fresh readout to avoid overwriting unrelated fields with stale data.
6. After writing, read the registers back and use `matches_readback()`. Only the fields specified by `operation_fields()` are compared, rather than entire TX and RX frames.

| Operation | Field checked after write |
|---|---|
| ON/OFF | R101 `& 0x0001` |
| Heat/Cool/Tank | R101 `& 0x0087` and R102 `& 0xFF00` |
| CH setpoint / CH compensation | R102 `& 0xFF00` / `& 0x00FF` |
| Heater / circulation pump | R101 `& 0x0008` / `& 0x0020` |
| DHW_Max | R105 `& 0x00FF` |
| DHW_Set / DHW_Comp | R106 `& 0xFF00` / `& 0x00FF` |
| Eco/Quiet/Turbo | R201 – value 0, 1 or 2 |

A Modbus write response is not the same as confirmation of the requested value. A function `0x10` response acknowledges the request at protocol level; it does not prove that the equipment is physically running. If the readout already matches the requested value, NanoHPi may skip the redundant write.

#### Example – DHW compensation +0.5°C

Actual controller capture from 2026-12-10:

```text
        R101 R102 R103 R104 R105 R106
Read:   DD05 421E 0000 DD01 DD64 541E
Write:  0005 421E 0000 0001 0464 541F
```

Full Modbus RTU frame (HEX):

```text
11 10 00 65 00 06 0C 00 05 42 1E 00 00 00 01 04 64 54 1F 14 3A
```

| Field | Value |
|---|---|
| Device address | `11` |
| Modbus function | `10` |
| Starting address | `00 65` |
| Register count | `00 06` |
| Data byte count | `0C` |
| Data | `00 05 42 1E 00 00 00 01 04 64 54 1F` |
| Modbus CRC16 (Low, High) | `14 3A` |

Code A = `00`, code B = `04`, new compensation = `(0x1F - 30) / 2 = +0.5°C`. The transport layer, not PyHaier, generates the CRC.

#### Example – A0B and A0C

Two consecutive writes captured from the controller:

```text
A0B: 50 → 49.5°C   0005 3C1E 0000 0001 0163 541E
A0C: 42 → 43°C     0005 3C1E 0000 0001 0263 561E
```

The regular DHW setpoint and maximum DHW temperature are separate parameters.

#### Python usage example (offline)

Place the `PyHaier/` directory on the Python import path:

```python
import PyHaier as hp

rx = [0xDD05, 0x421E, 0x0000, 0xDD01, 0xDD64, 0x541E]

print(hp.GetDHWMax(rx))  # 50.0
print(hp.GetDHWTemp(rx))  # 42.0

frame = hp.SetDHWCompensation(rx, 0.5)
assert hp.valid_words(frame, 6)
print(' '.join(f'{word:04X}' for word in frame))
# 0005 421E 0000 0001 0464 541F

# Example readback after the heat pump accepts the command:
readback = [0xDD05, 0x421E, 0x0000, 0xDD01, 0xDD64, 0x541F]
assert hp.matches_readback(frame, readback)
```

Validate the result type and length before passing it to the transport. Functions retain the historical API and may return `'ERROR'`, `-1`, `None` or a bad-payload-length message on invalid input.

### 5. Operating modes and diagnostic readings

When switching Heat/Cool, the controller sends operation `0x86` together with the target mode's water setpoint. `SetState(current, 'C', 20.0)` lets the host provide that value in the same frame. PyHaier does not store setpoints itself: NanoHPi maintains separate Heat and Cool banks and passes the appropriate value. If a bank has not yet been observed, the host uses initial values of 30°C (Heat) and 20°C (Cool). The current implementation persists banks to a file when the selected bank changes.

Eco/Quiet/Turbo performance modes are handled separately through R201:

| Mode | Write (TX) | Read (RX) |
|---|---|---|
| Eco | `0x0100` | `0x0000` |
| Quiet | `0x0101` | `0x0001` |
| Turbo | `0x0102` | `0x0002` |

`SetMode('quiet')` returns `[0x0101]`.

Selected diagnostic readings:

| Function | Register / block | Result |
|---|---|---|
| `Get3way()` | R141, mask `0x0600` | `0x0200`/`0x0400`: CH; `0x0600`: DHW; `0x0000`: no circuit indication |
| `GetPump()` / `GetHeater()` | R144, masks `0x0200` / `0x0100` | Reported ON/OFF operating status |
| `GetCompInfo()` | R241 | `[fset, fact, current, voltage, module_temp]` |
| `GetTwiTwo()`, `GetThiTho()` | R141 | Temperature pairs |
| `GetTdTs()`, `GetTao()`, `GetTdef()` | R241 | Refrigeration circuit temperatures |
| `GetPdPs()`, `GetTSatPd()`, `GetTSatPs()` | R241 | Target/actual pressures and saturation temperatures |
| `GetFanRpm()`, `GetEEVLevel()` | R241 | Fan RPM (experimental scale) and EEV opening level |

Target compressor frequency: R244 High, `GetCompInfo()[0]`. Actual compressor frequency: R243 Low, `GetCompInfo()[1]`. Both are in Hz without further scaling.

`Get3way()` describes the **active circuit**, not a confirmed physical valve actuator position. R144 reports operating status, not an independent flow measurement. For heater service tests, the host must maintain the proper sequence: circulation pump → heater; on shutdown, heater OFF → OFF confirmation → release the circulation-pump override. Factory safeguards must remain active. Do not change DHW limits beyond the permitted range of the heat pump and cylinder.

### 6. Project status and further validation

- A/B operation codes have been compared against captured original-controller writes. Field tests confirmed system ON/OFF, mode switching, Eco/Quiet/Turbo, both compensation settings, the heater/circulation-pump service test and A0B.
- Separate Heat/Cool setpoints still require final device testing, including after a restart.
- R103, some R104 bits and readout high-byte values (such as `DD` rather than `FF`) are not fully understood.
- Oil temperature B59 and runtime counters B5D/B5E are not yet verified. R150 is a possible compressor runtime counter, but its decoding is not confirmed.
- Some legacy decoders have not been validated across their full input range: for example, `GetCHTemp()` and `GetDHWTemp()` slice HEX strings rather than shifting bits directly, and the fan RPM scale is experimental. The encoding tables describe the protocol map, not a guarantee for every model and firmware.

This document describes the NanoHPi 1.5 alpha5 implementation and field observations; it is not an official manufacturer specification. Preserve original PyHaier authorship and license notices. Several decoders retain acknowledgements to Daniel Mentel. Verify the upstream project's license terms before redistribution.

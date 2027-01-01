#!/usr/bin/env bash
# NanoHPi 1.5 beta1 - installer
set -Eeuo pipefail
umask 077

SERVICE="haier.service"
# Pelny instalator przed restartem UART: aktualizacja bez startu uslugi.
DEFER_START="${HAIERPI_DEFER_START:-0}"
JOURNAL_RAM="${HAIERPI_JOURNAL_RAM:-1}"
WEB_UPDATE="${HAIERPI_WEB_UPDATE:-0}"
ROOT="${HAIERPI_ROOT:-}"
ROOT="${ROOT%/}"
BASE_DIR="${ROOT}/opt/haier"
CONFIG="${ROOT}/opt/config.ini"
BACKUP_DIR="${ROOT}/var/backups/haierpi"
DROPIN="${ROOT}/etc/systemd/system/haier.service.d/20-haierpi-15.conf"
PYTHON="${BASE_DIR}/env/bin/python"
ARCHIVE_NAME="HaierPi_1.5_beta1.tar.gz"
EXPECTED_ARCHIVE_SHA256="014697698836ac85b4b69f07142e66ac6a0e620cb6418e20d626866e27a22459"
ARCHIVE_URL="${HAIERPI_ARCHIVE_URL:-https://raw.githubusercontent.com/kamilostatek/HPI-1.5/main/beta/HaierPi_1.5_beta1.tar.gz}"
# Uzupelniane przez validation/package/build_release.py dla WSZYSTKICH plikow runtime.
# Szablon bez manifestu odmawia instalacji przed zatrzymaniem uslugi.
EXPECTED_RUNTIME_JSON='{"HPi/GPIO.py":"ba50fa0a264137535b7389a05c45d4e703f73b29cff02f2007bc6962e83df13d","HPi/__init__.py":"bb1e16ce7ce4366ef4969b0892fb41314e525af2f5eff93621858cc188cc4ad3","HPi/board_leds.py":"4f1c41bf69e0e70ef750163168749b6580974443c1d53a1f54f3edd5e7b9caf9","PyHaier/Get3way.py":"8e68ca56e1ea755049470be22d75fb41edd37a34f24895f294510993e40d2a20","PyHaier/GetAntifreeze.py":"077574e4f128dd364eb23e00ff5624937e19e287a3442a18328059e6d934f8fa","PyHaier/GetArchError.py":"f192292fe316dfd1e94f8637a3444bd37980479184e7347ff042003c069949ad","PyHaier/GetCHTemp.py":"2734217113beeadbb74f885d0b5b21327baab768e3808dac337416afe3e7fdf3","PyHaier/GetCompInfo.py":"5cd4df9ececb11bf680bf1dcde679ea8be52f068b53634af20b9a1889f62e67b","PyHaier/GetDHWCompensation.py":"27ebf0972deda5d677836f669771fc28f3f638880adf662d23950579b0691d99","PyHaier/GetDHWCurTemp.py":"6611d75556ecb990e20e64d10f619c0d30070f62ca8e535741b2614e07ab255d","PyHaier/GetDHWMax.py":"bfacf847bbc11a1689c73bf135da65cdde67c057e3bdd0269e8d155c245ef159","PyHaier/GetDHWTemp.py":"2d7acaab0bc78c5d57da15c444be0de68881b66f9176372ec647271d4065baec","PyHaier/GetDefrost.py":"a772c74949e4644ba0890d1433f24a3fc71d0ba13ada9285da749f31a8382a45","PyHaier/GetEEVLevel.py":"798117103bdfd76b4c3e188e3af0c9cc24d5ab6388d1a601d29a16967f836cba","PyHaier/GetError.py":"8695338f2f10665f109b3511f17482cb27d935c1194f05762b72802b9c2a2df3","PyHaier/GetFanRpm.py":"c40d88f0b134e6f2c97b2dd95e4dc43edff273c7b45afd52dc671b7208a1e773","PyHaier/GetFirmware.py":"c862b0b15813d262bbaac57b230694bb5fa36c582530594a9d872c9507676de7","PyHaier/GetHeater.py":"a5079736a71086a2b1d280b7a9d1fa70d878198f3f70f15c9e94555bcf2f0c13","PyHaier/GetLastError.py":"fb956adeb7e8452275b4e8d0f8f9bd109dd672e7be9a93baaddfc7c240c58d5f","PyHaier/GetMode.py":"b9d6ea18793aa5343fc62bfcc7b18c54080cd945e4a9be536700585a036b4aed","PyHaier/GetPdPs.py":"6cf2c1be67c8f483c43718ce2aadb4dcb2e2a2a8f151dc0a084475b3d024516c","PyHaier/GetPump.py":"edb90e98573c8630a9c98130b38b0776b76c1c892100f71b9751418fd6c32a3e","PyHaier/GetState.py":"9bee1431daff7db7db3ddca8f16a2f90c439b59724e36a1a3bd4e138fd549351","PyHaier/GetTSatPd.py":"1309a483e7a5999dc16ca4d672c4f0a51777cf11196053e2c49fb58ac35a1dbc","PyHaier/GetTSatPs.py":"69ea7b4493a2a2d8d598d10bd89e244dbc62159decc33cf96adb428fdd004467","PyHaier/GetTao.py":"631d090aa5c294ddd3c10a1e64c20fa3bdaa17195afee4413ee6e3e15256c32d","PyHaier/GetTdTs.py":"415a1daf2a1caa60b53414ff80db1e644a44dafb8fb40b2bba3fbd0bcb7e6411","PyHaier/GetTdef.py":"1b2ab85ded123db8ed8fc707a9bf5d10d697949c7b168d4b3284ff3a386b5fa1","PyHaier/GetTempCompensation.py":"80c8491d68bbe17c232f394ccfe90f790717bf0dfdc9d33433c11c5ca9589390","PyHaier/GetThiTho.py":"98dc002396a5682e2425d85f2fe08bb1489ae32b9a766fe17855199c66ede275","PyHaier/GetTwiTwo.py":"80a1baa7c34552b190447754242c98c3a0d61748bc6763a3415fbb0c3959b821","PyHaier/SetCHTemp.py":"08ff812dbe3332a6eeea78a3e86ddf370f05de69ed6922c344968d2aadce3a4b","PyHaier/SetDHWCompensation.py":"1c84ef158ecb26a14a890d45b224e304442b4aafadbfe18a47da436eaece00a1","PyHaier/SetDHWMax.py":"8a5424493025ba75a392d46bd156100a173511b8c7a8aff8fdfba53d0708aa80","PyHaier/SetDHWTemp.py":"c826b1a37e554c7b254e14306a0e06ff7850c711c4dc23b41c4bf0abb99b99b0","PyHaier/SetHeater.py":"8f138be5f319f15744abc3e27385b4d1f087a8c5f27db05c1ae781393971be9d","PyHaier/SetMode.py":"5286a553e00f0c18f07f8dfe7202ca4e8a97ddab4ec130148c51f8df58d9bfb4","PyHaier/SetPump.py":"5d3f46a72d394e0c173f8f972c896351c60d4dc9391363481a40b69d4a931068","PyHaier/SetState.py":"04808d0198155837fd055b21b3cc93566079994479c75b82f0dfb76a1ccc69df","PyHaier/SetTempCompensation.py":"683c56585eb9f91caf722f22c050f27ffbd11f42c769b830d9be3b8c078de265","PyHaier/__init__.py":"c5205bc555d01d4e33055f7b6d8462f5f6973a750421ac7b8704c1fc27fd6dbd","PyHaier/frames.py":"4c17c625a30d0b9a0d69630151b29b2e59f5f401e5c0c349ac2134abcc8eb63b","compressor_cycles.py":"1591681d217adb485d6a993379ce5747fa6e421d4bb20da2c2c352441db0d57d","energy_meter.py":"170281d843ae27376856934e7f9e52d699c3cd2b3066e788895f962360fa7823","haierpi_csv_export.py":"f45b67b32b4f310170a4fa1db844c3e4804b7db597c5387d07650198f4f29a65","haierpi_diagnostics.py":"a12fdca95e5a1e9dc247d9943568793d5bd20dfe0215d6b6dfd9cb5b426f784b","haierpi_energy.py":"62381f6cc8e3fde9b12786557785f8ec1fbe7d4d81342365e2e2fdf90f87f98f","haierpi_maintenance.py":"3f7a1f69fc48df01f03907e34a8b34ab06c831b114fce39ebf277ee4816ab013","haierpi_reference.py":"011a37af7d8b5285ba6b7b979dfce749eb109241113135a62ba885d3b99e1b06","haierpi_storage.py":"65fc345e3295cbdbd5e28d54f2ddeff8882c3530022df3c614285def7f1e5581","haierpi_update.py":"34ee7727646528f7eb91b81e7f58cf4ae2036d893fe96b95378ecaf748aeacfd","main.py":"a49ad88d22475792713ce1e4c99b4b6da7b9885185ffbc7bdbedb1f2ee6ee9da","smart_advisor.py":"551072849de0603a8636bfa923173e5ff775e191206d2243967213a530a751dd","smart_anti_adapter.py":"3d4afd148f6c782dc5c2703f27218126e56417305d139d5f4b12bc137ec94ec6","smart_anti_drive.py":"4175b9fd69a6be1809b4bae7c0c21a71e10ecb1c645185639ab6ce17f15f5723","smart_anti_onoff.py":"111ba49fe149f315eb42a926eea860e8aad466a5196d93b8c5d98fea36d3a91a","static/advisor.css":"e3aa18a1fdf99431b662e4b97ef2b5ab33b1112f5d96e620a5051d7d9509a0e5","static/advisor.js":"e9078c5d960a6b051f58bd2fd62bbb0e5d0b7e5e974e7210cb719fa81ab7eb4a","static/backup_settings.js":"883c8f8e2dc25ce5aaf821b03217cde2003b2717d6f60b73f03f2702b2ffa571","static/bootstrap-icons.woff":"bb1de989b83970f6f4e54de1cd974c5cba55b73582da5e1b225a6d0edf029483","static/bootstrap-icons.woff2":"476adf42b40325098fcfa8b36ab3e769186bb4f6ce6a249753e2e1a9c22bf99e","static/compressor_cycles.js":"26ad2fd81bba56be0e468a0750e97081b1cefc4e189590b4d3c6dfd4ad6a6c53","static/custom.js":"d4fe4815fe266ac37abd3504ec2d75aa2dceeffe6ce234afedbe7ea15160831b","static/dark.css":"6e0212455d51e32f275c960d54454f3c522cdea62ac78f4c746a68f57efaf9c7","static/dashboard94.css":"83b880e6b65241db335d4f2dc90a7fd84cda691e5b36384ea85a35b9aba82484","static/diagnostics.css":"4d4eadf3bd2422ccc10ca5f6e9dba477dab8b5c4443d22d56e9e0b4dca89e4a8","static/diagnostics.js":"8deae3ba60d23b518964f2915721239c2ada38ce6a1bd6040da39918c9eb782c","static/energy-bars.css":"02cd5bb4a6633d93788022d6f3b2e1e981262b63a1f125d1fe00315c0c788d96","static/energy-bars.js":"281518296d2b331e77a74b718a4315f0ede4283161a282d23f89ee24d311ac2a","static/favicon.ico":"7feba57a19460b6c674105a2a7a5f65d55db69415cd74b42beda3d6014e58c81","static/flags/en.svg":"452183ba6f1dbbbb18cd85fb66c9cbf751b1c13a805416d9ce6eb8496da71e8a","static/flags/pl.svg":"32abd89415c7bbdef7b1ea61ab9f0adb70736fc0ad2c3261b2ace061ac167c48","static/font.css":"c86b14f2422c75a482adb3355a34a0d83df7f8f651e1e1798a24406c27b6868b","static/hpi-login-logo.webp":"bac76bad3b3bcd066c16291eea67c876f42466bf220e16ca1e2a2377139247fb","static/hpi_status.js":"9d3e616c8cab412a7bb01c0257e7d5a8069059796d15d977cf873974076f7206","static/icon512_maskable.png":"66d194c8759fab1e060e89a5a5b9e0b1337f475abf16f21493017e912db59e90","static/icon512_rounded.png":"2e3bad58e302b667d2519ab2f1d679b4ec9e23849fbdc430451211571f60af43","static/jquery.dark.schedule.css":"d78426f42b3c01891398123cb49823ae38efaae7bc4d16ce65c52e7b3028eb1a","static/jquery.light.schedule.css":"ce753d1a80cb9744114d9a3520b33ac6d2f49defb558e00af9cd4f2a8661929f","static/jquery.schedule2.js":"9104d3217645861514e366f387f6c9dc1f7869c885850c5bfa85bec1aa7d7ecf","static/layout.css":"8774a9563608ea7ce09dd6bbde685861a71693722be9d8a6e5e61e7e5415e2eb","static/light.css":"b166631d0898f5fbe179400ea31aeccf0f56a61977cea7d56b3d6464a12fa2df","static/locales/en/translation.json":"1b59e2dd7776a27addd992efc9e238fc9eb111add660c761719f6f1ab8908499","static/locales/pl/translation.json":"270b92a0db1e0cbf5bb18e63c63d9fcf46dd6e93850331125922236af54ccd7b","static/longtouch.js":"5460761802214c68572e428c8fbca07f5d86fc8ee5baad08fbe7029900db6f54","static/manifest.json":"8e2033feda4f0ba7c85e00b5902792e98a7b4ca52e59d3e3935fbd37ee5b53f1","static/person.svg":"4ab39c9c7e2b1d1d678435548fb999626d25ea5f8d395a341c4f6971e51a2ff9","static/scheduler-week.css":"3157f3e5b8022e4848335e363e5a93bd7e14c96cb32d69fde77acaa2355e6660","static/scheduler-week.js":"017e8f40b958b992e1646f984092bf7b97cfcf77ec01815877e95c3348e88962","static/schematic-front.webp":"941350add0c898f08183c642389d8407a55b3ce07304d8eb599782e97a7bd841","static/schematic-hpi-logo.webp":"2c4af7709d7f3b66de4071198f4b6ff97d28cd20c95b21a21565240767e30045","static/schematic.css":"577f37a5d36b51837be86ff7316c1929533e1c7fafb2e3ff24a863c69d382664","static/schematic.js":"0942f9f1614a728df0300d6e1f5158e925d115a37720d644e86bf786b21b6816","static/scripts.js":"d923d0e6c079d8674a7d55eb3f79066d2c799bfef5a5249534cb8939452b85e7","static/socket.js":"36032017f64575f62d98f5d18642812dd3b387a2bfdeb0abf553c9e3ed449f94","static/styles.css":"c922feb06e82fc2008d294ea57d11c30b92513931a31e923218a04ff0d1664b8","static/sweetalert2.min.js":"943ca531cc40261ab2aae143ea52cdf28d889c89b37ea4a65c8647f8604dcc90","static/update.js":"17c8785d61f56cf342b355a7ff43cfa139944c6a5223cb968e9e6802ed6ea0d0","static/vendor/LICENSES.md":"63397b0b7b27f92fff63db587ba9f23fd37b345837ff45830355337ee57491bb","static/vendor/bootstrap.bundle-5.3.6.min.js":"cb789b7cec81aa580177e1b3c0561011539974d243d3a1de0d78a1a278015cab","static/vendor/jquery-3.6.0.min.js":"ff1523fb7389539c84c65aba19260648793bb4f5e29329d2ee8804bc37a3fe6e","static/vendor/jquery-ui-1.13.3.min.js":"b30d2234d5e63896d085816e0bd385da43a50f929029ed72e657c19f80bd4a38","static/weather_advisor.js":"ee613a65385facc037959350ef9cda53e5e8e16df01e76a1e55f4d4ce7602ee9","static/welcome.js":"5cd8c7f4cf3bc82ba2a76956c2dfd9f3776a204bb11ce64f4f08054e3e1d1032","templates/advisor.html":"974e087c00187b3ebb54de5f0a33a1dcb0099d2712914af1f8444d5fe457f986","templates/backup.html":"d18fe758bbf6e212dfd1505850d0fa0ac28cd3f2157d2bdb3d9123026d2e8b28","templates/backup_settings.html":"25f899332e88955e1288cbcc70c05a74c140f928b213fa48c7cc2b2775ec874c","templates/base.html":"18c5040d790eb3fd10b103eda219dddbf5171b5688358da4cb84dc47ad808331","templates/charts.html":"417b001856e1f24caf3b95c9d51fa169bfc3d8c1e1df882880d0445b580f75a4","templates/energy.html":"0006dad17d332450f8e885ae4c8c7de497b4f612ec5a67fa343dcd6692a9aedf","templates/index.html":"82a5a3861e9ec0c78e381afbc093f34fa51a330330621ae77a74563ba06d3489","templates/index_classic.html":"ea17265b7f7af7e5159da50d2e2af4fb849ef35cb322c85885bfba3820bb2615","templates/login.html":"dff0436ba1224c583e7fc68a9a2b7f611be47a0f2a183ea60bb11d8b1ee0dca6","templates/parameters.html":"8df439ce802f341daeffafe73a362ff19a74ad03a9e9ddb5de8bbf3fc4f025e0","templates/restore.html":"77f51681ab106433fd0c18d0287c45d9686b0b36dd11926b71485b134a8a50e1","templates/scheduler.html":"92dce8c0c55636bfc85e994c37ae13d8cc2fbe67d665c2eba3837d35badf6a13","templates/schematic.html":"30eb9641b6f3cd14584a8460bb42e574fd24fd137c40820f5d424253faffa3e4","templates/service_diagnostics.html":"821e4951836f31b4f4f534d1aa49cd7ec3578279351d3de195a7afbc0252bd17","templates/settings.html":"d35c174d7462b4c293966a2722e9c7a625935d62a6e1484819f22050a5ccc037","templates/update_settings.html":"2213212df513154b0e4fe7210b16071a05fcc280841680eb6c70c8609cfab75b","templates/weblog.html":"da364110739de0f0b8736939d029e2a708ffd93310d3a8c74284fd92142b5f60","weather_advisor.py":"ed6f3b747e754c9c5db35eeb297662ebb7bb25ba0d061ee703f6b82f11094f62"}'

msg() { printf '%s\n' "$*"; }
fail() { msg "BLAD: $*" >&2; exit 1; }
[[ "${EUID}" -eq 0 ]] || fail "Uruchom instalator jako root."
(( $# <= 1 )) || fail "Uzycie: bash install_beta1.sh [sciezka_do_archiwum]"

# Wspolna blokada z rollback.sh (takze przy instalacji odroczonej).
command -v flock >/dev/null || fail "Brak flock (util-linux)."
mkdir -p "$BACKUP_DIR"
chmod 0700 "$BACKUP_DIR"
exec 9>"$BACKUP_DIR/.operation.lock"
flock -n 9 || fail "Trwa inna aktualizacja lub przywracanie NanoHPi."

SYSTEMCTL="$(command -v systemctl || true)"
[[ -n "$SYSTEMCTL" ]] || fail "Nie znaleziono systemctl."
[[ -f "$BASE_DIR/main.py" && -d "$BASE_DIR/static" && -d "$BASE_DIR/templates" ]] || fail "Brak istniejacej instalacji w $BASE_DIR."
[[ -f "$BASE_DIR/users.json" && -f "$CONFIG" ]] || fail "Brak users.json lub config.ini."
[[ -x "$PYTHON" ]] || fail "Brak interpretera Python istniejacej instalacji: $PYTHON"
"$SYSTEMCTL" cat "$SERVICE" >/dev/null || fail "Nie znaleziono uslugi $SERVICE."
[[ "$JOURNAL_RAM" == 0 || "$JOURNAL_RAM" == 1 ]] || fail "HAIERPI_JOURNAL_RAM musi wynosic 0 lub 1."
[[ "$DEFER_START" == 0 || "$DEFER_START" == 1 ]] || fail "HAIERPI_DEFER_START musi wynosic 0 lub 1."
[[ "$WEB_UPDATE" == 0 || "$WEB_UPDATE" == 1 ]] || fail "HAIERPI_WEB_UPDATE musi wynosic 0 lub 1."
[[ "$WEB_UPDATE" == 0 || "$DEFER_START" == 0 ]] || fail "Aktualizacja WWW nie moze byc odroczona."
if [[ "$DEFER_START" == 1 ]]; then
    [[ "$("$SYSTEMCTL" is-active "$SERVICE" || true)" == inactive ]] || fail "Tryb odroczony wymaga zatrzymanej uslugi."
    [[ "$("$SYSTEMCTL" is-enabled "$SERVICE" || true)" == disabled ]] || fail "Tryb odroczony wymaga wylaczonego autostartu."
fi

PYHAIER_DIR="$("$PYTHON" -c 'import sysconfig; print(sysconfig.get_path("purelib"))')/PyHaier"
[[ "$PYHAIER_DIR" == "$BASE_DIR/env/"* && -d "$PYHAIER_DIR" && ! -L "$PYHAIER_DIR" ]] || fail "Nieprawidlowa lokalizacja PyHaier: $PYHAIER_DIR"

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/haierpi-15.XXXXXXXX")"
STAGE="$WORK_DIR/stage"
mkdir -p "$STAGE"
STOPPED=0
CHANGED=0
UPDATED_DROPIN=0
OLD_DROPIN=0
BACKUP=""
INSTALL_COMMITTED=0

finish() {
    local rc=$?
    trap - EXIT
    if (( rc != 0 )); then
        if (( INSTALL_COMMITTED )); then
            msg "Aktualizacja zainstalowana. Gotowosc niepotwierdzona."
        else
            msg "Instalacja nie powiodla sie (kod $rc)."
        fi
        if (( STOPPED )); then
            if (( CHANGED )); then
                msg "Przywracam poprzednie pliki z kopii..."
                "$SYSTEMCTL" stop "$SERVICE" >/dev/null 2>&1 || true
                rm -rf -- "$PYHAIER_DIR" "$BASE_DIR/PyHaier"
                rm -rf -- "$BASE_DIR/HPi" "$BASE_DIR/static" "$BASE_DIR/templates" "$BASE_DIR/main.py" "$BASE_DIR/haierpi_maintenance.py" "$BASE_DIR/haierpi_diagnostics.py" "$BASE_DIR/smart_anti_onoff.py" "$BASE_DIR/smart_anti_drive.py" "$BASE_DIR/smart_anti_adapter.py" "$BASE_DIR/compressor_cycles.py" "$BASE_DIR/energy_meter.py" "$BASE_DIR/haierpi_energy.py" "$BASE_DIR/haierpi_csv_export.py" "$BASE_DIR/smart_advisor.py" "$BASE_DIR/haierpi_reference.py" "$BASE_DIR/haierpi_storage.py" "$BASE_DIR/haierpi_update.py" "$BASE_DIR/__pycache__"
                if [[ -n "$BACKUP" && -f "$BACKUP" ]]; then
                    # Remove newly introduced checkpoints before restoring the
                    # full pre-update snapshot (tar restores existing copies).
                    rm -f -- "$BASE_DIR/logs/advisor_thermostat.json.gz" "$BASE_DIR/logs/sd_stats.json" \
                        "$BASE_DIR/logs/energy_history.sqlite3" "$BASE_DIR/logs/energy_history.sqlite3-journal" \
                        "$BASE_DIR/logs/energy_history.sqlite3-wal" "$BASE_DIR/logs/energy_history.sqlite3-shm"
                    tar -xzf "$BACKUP" -C "${ROOT}/opt" || msg "UWAGA: Przywracanie kopii nie powiodlo sie: $BACKUP"
                fi
            fi
            if (( UPDATED_DROPIN )); then
                if (( OLD_DROPIN )); then
                    cp -a "$WORK_DIR/previous-dropin.conf" "$DROPIN" || true
                else
                    rm -f -- "$DROPIN"
                fi
                "$SYSTEMCTL" daemon-reload || true
            fi
            if [[ "$DEFER_START" == 0 ]]; then
                "$SYSTEMCTL" start "$SERVICE" || msg "UWAGA: Nie udalo sie uruchomic poprzedniej uslugi."
            else
                "$SYSTEMCTL" disable --now "$SERVICE" >/dev/null 2>&1 || msg "UWAGA: sprawdz stan uslugi."
            fi
        fi
    fi
    rm -rf -- "$WORK_DIR"
    exit "$rc"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# 1. Znajdz lub pobierz archiwum, zanim zatrzymasz dzialajaca usluge.
msg "NanoHPi 1.5 beta1 - aktualizacja"
ARCHIVE=""
if (( $# == 1 )); then
    [[ -f "$1" ]] || fail "Nie ma archiwum: $1"
    ARCHIVE="$1"
elif [[ "${BASH_SOURCE[0]:-}" != "" && -f "${BASH_SOURCE[0]:-}" ]]; then
    SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
    for candidate in "$PWD/$ARCHIVE_NAME" "${SCRIPT_DIR:-/nonexistent}/$ARCHIVE_NAME" "${ROOT}/root/$ARCHIVE_NAME"; do
        if [[ -f "$candidate" ]]; then ARCHIVE="$candidate"; break; fi
    done
fi

if [[ -z "$ARCHIVE" && -z "$ARCHIVE_URL" ]]; then
    fail "Nie znaleziono lokalnego archiwum $ARCHIVE_NAME. Przekaz sciezke do pliku."
fi
if [[ -z "$ARCHIVE" ]]; then
    command -v curl >/dev/null 2>&1 || fail "Brak curl do pobrania paczki."
    msg "Pobieram aktualizacje..."
    ARCHIVE="$WORK_DIR/$ARCHIVE_NAME"
    curl --fail --location --silent --show-error --retry 3 --connect-timeout 20 --max-time 180 \
        --output "$ARCHIVE" "$ARCHIVE_URL" || fail "Nie udalo sie pobrac archiwum z: $ARCHIVE_URL"
fi

printf '%s  %s\n' "$EXPECTED_ARCHIVE_SHA256" "$ARCHIVE" | sha256sum -c --status - || fail "Nieprawidlowa suma SHA-256 archiwum."

# 2. Bezpieczne rozpakowanie TYLKO plikow programu (bez instrukcji, testow, tools, env).
#    Dodatkowo sprawdzenie wersji kodu, aby nie wgrac przypadkiem starszej paczki.
"$PYTHON" - "$ARCHIVE" "$STAGE" "$EXPECTED_RUNTIME_JSON" <<'PY'
import ast
import hashlib
import json
import pathlib
import sys
import tarfile

archive, stage, expected_json = sys.argv[1:]
try:
    expected = json.loads(expected_json)
except (TypeError, ValueError):
    raise SystemExit('Instalator nie zawiera manifestu wydania. Uzyj kompletnego instalatora beta1 z paczki.')
if not isinstance(expected, dict) or not expected:
    raise SystemExit('Nieprawidlowy manifest wydania.')
root_python = ('main.py', 'haierpi_maintenance.py', 'haierpi_diagnostics.py', 'smart_anti_onoff.py',
               'smart_anti_drive.py', 'smart_anti_adapter.py', 'compressor_cycles.py', 'energy_meter.py', 'haierpi_energy.py', 'haierpi_csv_export.py', 'smart_advisor.py', 'weather_advisor.py', 'haierpi_reference.py', 'haierpi_storage.py', 'haierpi_update.py')
base = pathlib.Path(stage)
required = {
    'static/favicon.ico',
    'main.py', 'haierpi_maintenance.py', 'haierpi_diagnostics.py', 'smart_anti_onoff.py',
    'smart_anti_drive.py', 'smart_anti_adapter.py', 'compressor_cycles.py', 'energy_meter.py', 'haierpi_energy.py', 'haierpi_csv_export.py', 'smart_advisor.py', 'weather_advisor.py', 'haierpi_reference.py', 'haierpi_storage.py',
    'templates/advisor.html', 'static/advisor.css', 'static/advisor.js', 'static/weather_advisor.js',
    'templates/base.html', 'templates/settings.html', 'templates/energy.html', 'templates/schematic.html',
    'templates/backup_settings.html', 'static/backup_settings.js',
    'haierpi_update.py', 'templates/update_settings.html', 'static/update.js',
    'templates/scheduler.html', 'static/scheduler-week.js', 'static/scheduler-week.css',
    'static/schematic.css', 'static/schematic.js', 'static/schematic-front.webp', 'static/schematic-hpi-logo.webp',
    'static/custom.js', 'static/socket.js', 'static/hpi_status.js',
    'static/diagnostics.js', 'static/diagnostics.css', 'templates/service_diagnostics.html',
    'static/vendor/LICENSES.md', 'PyHaier/__init__.py', 'HPi/GPIO.py', 'HPi/__init__.py',
}
if not required.issubset(expected):
    raise SystemExit('Manifest nie zawiera wszystkich wymaganych plikow beta1.')
found = set()
total = 0
with tarfile.open(archive, 'r:gz') as tf:
    for item in tf:
        parts = pathlib.PurePosixPath(item.name).parts
        if not parts or item.name.startswith('/') or '..' in parts or '\\' in item.name:
            raise SystemExit('Niebezpieczna sciezka w archiwum: ' + item.name)
        if not item.isfile() and not item.isdir():
            raise SystemExit('Niedozwolony typ pliku w archiwum: ' + item.name)
        if item.isdir():
            continue
        rel = '/'.join(parts[1:] if parts[0] == 'HaierPi_1.5' else parts)
        if rel not in root_python and not rel.startswith(('static/', 'templates/', 'PyHaier/', 'HPi/')):
            raise SystemExit('Niedozwolony plik runtime: ' + rel)
        # README i opisy zmian nie sa instalowane. Noty licencyjne bibliotek pozostaja.
        if rel.endswith(('.md', '.rst', '.txt')) and rel != 'static/vendor/LICENSES.md':
            raise SystemExit('Plik dokumentacji poza paczka runtime: ' + rel)
        if not rel or rel.startswith('/') or '/..' in rel:
            raise SystemExit('Nieprawidlowa sciezka docelowa: ' + rel)
        if item.size > 15 * 1024 * 1024:
            raise SystemExit('Plik przekracza dozwolony rozmiar: ' + rel)
        total += item.size
        if total > 50 * 1024 * 1024:
            raise SystemExit('Archiwum zawiera zbyt duzo danych')
        if rel in found:
            raise SystemExit('Powtorzona sciezka w archiwum: ' + rel)
        if rel not in expected:
            raise SystemExit('Plik spoza manifestu wydania: ' + rel)
        found.add(rel)
        dest = base / rel
        dest.parent.mkdir(mode=0o755, parents=True, exist_ok=True)
        src = tf.extractfile(item)
        if src is None:
            raise SystemExit('Nie mozna odczytac pliku: ' + rel)
        with src, dest.open('wb') as target:
            while True:
                chunk = src.read(1024 * 1024)
                if not chunk:
                    break
                target.write(chunk)
        dest.chmod(0o644)

missing = set(expected) - found
if missing:
    raise SystemExit('W paczce brakuje: ' + ', '.join(sorted(missing)))
for rel, expected_hash in sorted(expected.items()):
    actual = hashlib.sha256((base / rel).read_bytes()).hexdigest()
    if actual != expected_hash:
        raise SystemExit('Zla wersja pliku ' + rel + ': ' + actual)
for rel in (r for r in expected if r.endswith('.py')):
    ast.parse((base / rel).read_bytes(), filename=rel)
main_tree = ast.parse((base / 'main.py').read_bytes(), filename='main.py')
versions = [ast.literal_eval(node.value) for node in main_tree.body if isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == 'version' for t in node.targets)]
if versions != ['1.5 beta1']:
    raise SystemExit('Niezgodna wersja main.py: oczekiwano 1.5 beta1.')
PY

# The manually trusted SSH installer may pin the publisher key once. A failed
# network/bootstrap check does not stop a local/manual installation. The web
# updater cannot bootstrap or replace the trust anchor.
if [[ "$WEB_UPDATE" == 0 && -z "$ROOT" ]]; then
    key_args=(--bootstrap)
    if [[ -n "${HAIERPI_UPDATE_PUBKEY:-}" ]]; then key_args+=("$HAIERPI_UPDATE_PUBKEY"); fi
    if ! "$PYTHON" -I -B "$STAGE/haierpi_update.py" "${key_args[@]}"; then
        msg 'UWAGA: Nie przypieto klucza wydawcy. Aktualizacje WWW beda niedostepne do czasu przypiecia klucza przez SSH.'
    fi
fi

# 3. Przygotuj konfiguracje bez zmiany aktualnie uzywanego pliku.
#    Zachowujemy wartosci, komentarze i dane logowania; migrujemy tylko
#    usuniete opcje Smart oraz opcjonalne uzywanie FLimit.
CONFIG_BEFORE_HASH="$(sha256sum "$CONFIG")"
DHW_USE="${HAIERPI_DHW_USE:-}"
if ! "$PYTHON" - "$CONFIG" <<'PY_CHECK_DHW'
import re, sys
section = None
with open(sys.argv[1], encoding='utf-8-sig') as fh:
    for line in fh:
        m = re.match(r'^\s*\[([^]]+)\]', line)
        if m:
            section = m.group(1).strip().upper()
        if section == 'SETTINGS' and re.match(r'^\s*dhwuse\s*=', line, re.I):
            sys.exit(0)
sys.exit(1)
PY_CHECK_DHW
then
    if [[ -z "$DHW_USE" ]]; then
        if [[ -r /dev/tty ]]; then
            read -r -p 'Czy korzystasz z CWU? [t/n]: ' answer </dev/tty
            case "$answer" in [Tt]*) DHW_USE=1;; [Nn]*) DHW_USE=0;; *) fail "Odpowiedz t lub n.";; esac
        else
            fail "Brak dhwuse. Uruchom interaktywnie albo ustaw HAIERPI_DHW_USE=0 lub 1."
        fi
    fi
    [[ "$DHW_USE" == 0 || "$DHW_USE" == 1 ]] || fail "HAIERPI_DHW_USE musi wynosic 0 lub 1."
fi

"$PYTHON" - "$CONFIG" "$WORK_DIR/config.ini" "$DHW_USE" <<'PY'
from collections import OrderedDict
import math
import re
import sys

source, target, dhw_use = sys.argv[1:]
with open(source, 'r', encoding='utf-8-sig', newline='') as fh:
    original = fh.read()
if '\r\n' in original:
    newline = '\r\n'
else:
    newline = '\n'

section_re = re.compile(r'^\s*\[([^]]+)\]\s*(?:[#;].*)?$')
key_re = re.compile(r'^\s*([^=:#\s][^=:]*?)\s*[=:]')
smart_keys = {}
section = None
for line in original.splitlines():
    match = section_re.match(line)
    if match:
        section = match.group(1).strip().upper()
    elif section == 'SETTINGS':
        match = key_re.match(line)
        if match and not line.lstrip().startswith(('#', ';')):
            key = match.group(1).strip().casefold()
            if key.startswith('smart_anti_onoff'):
                smart_keys[key] = line[match.end():].strip()

old_max_key = 'smart_anti_onoff_max_offset'
old_sim_key = 'smart_anti_onoff_dry_run'
legacy_max_key = 'smart_anti_onoff_max_compensation'
flimit_key = 'smart_anti_onoff_use_flimit'
obsolete_keys = {old_max_key, old_sim_key, legacy_max_key, 'smart_anti_onoff_a03_live'} | {
    'smart_anti_onoff_' + mode + '_limit_hz'
    for mode in ('quiet', 'eco', 'turbo', 'flimit')
}
# Preserve enabled state for real REV8/9 and REV10 configurations; never
# activate historical dry-run installations merely by updating.
was_simulation = (smart_keys.get(old_sim_key) != '0'
                  if old_sim_key in smart_keys else
                  legacy_max_key not in smart_keys and flimit_key not in smart_keys)
disable_old_simulation = (smart_keys.get('smart_anti_onoff') == '1'
                          and was_simulation)

entries = OrderedDict([
    ('MAIN', OrderedDict([('ui_font', 'inter')])),
    ('SETTINGS', OrderedDict([
        ('dhwuse', dhw_use or '0'),
        ('flimit_manual_state', '0'),
        ('zone_frost_enable', '0'), ('zone_frost_temp', '-5'), ('zone_frost_mode', 'quiet'),
        ('zone_warm_enable', '0'), ('zone_warm_temp', '10'), ('zone_warm_mode', 'quiet_flimit'),
        ('emergency_intemp', '20.0'), ('dhwtemp', 'builtin'),
        ('dhw_heater_assist_below_temp', '10'), ('dhw_heater_assist_enable', '0'),
        ('anti_legionella_temp', '60.0'), ('anti_legionella_enable', '0'),
        ('dhwnolimit_mode', 'turbo'), ('direct_inside_settemp', '22.0'),
        ('antifreeze_custom_enable', '0'), ('antifreeze_custom_outtemp', '1'),
        ('antifreeze_custom_twi', '4'), ('antifreeze_custom_two', '4'),
        ('antifreeze_custom_runtime_min', '0.5'), ('service_test_duration_s', '30'),
        ('thermostat_on', '1'), ('heatingcurve_last', 'manual'),
        ('restore_state_on_boot', '1'),
        ('intemp_builtin_offset', '0.0'),
        ('outtemp_builtin_offset', '0.0'),
        ('tao_offset', '0.0'),
        ('smart_anti_onoff', '0'),
        ('smart_anti_onoff_interval_min', '5'),
        ('smart_anti_onoff_post_defrost_min', '10'),
        (flimit_key, '1'),
        ('smart_anti_onoff_frost_bypass', '0'),
        ('smart_anti_onoff_frost_temp', '-10.0'),
        ('delta_guard_hysteresis_c', '0.4'),
        ('delta_guard_post_defrost_min', '10'),
        ('delta_guard_interval_min', '5'),
        ('delta_guard_confirm_s', '60'),
    ])),
    ('HOMEASSISTANT', OrderedDict([('dhwsensor', '')])),
    ('MQTT', OrderedDict([('snapshot_interval_s', '30')])),
    ('ENERGY', OrderedDict([
        ('mode', 'estimate'),
        ('pump_w', ''),
        ('heater_w', ''),
        ('standby_w', ''),
        ('crankcase_w', ''),
        ('crank_on_c', ''),
        ('crank_off_c', ''),
        ('ha_entity', ''),
        ('ha_power_entity', ''),
        ('price_kwh', ''),
        ('tariff_mode', 'single'),
        ('price_kwh_t2', ''),
        ('t2_start', '22:00'),
        ('t2_end', '06:00'),
        ('t2_start2', ''),
        ('t2_end2', ''),
        ('t2_weekend', '0'),
        ('t2_holidays', '0'),
        ('power_model', 'legacy'),
        ('k_slope', '0.01760'),
        ('k_offset', '0.05690'),
        ('k_max', '1.21'),
        ('cop_enabled', '0'),
        ('pump_model', ''),
    ])),
])
sections_present = set()
current = None
seen = set()
result = []
added = []
removed = set()

def flush_section():
    if current in entries:
        for key, default in entries[current].items():
            if key.casefold() not in seen:
                if result and not result[-1].endswith(('\r', '\n')):
                    result.append(newline)
                result.append('{} = {}{}'.format(key, default, newline))
                added.append('{}.{}'.format(current, key))

for line in original.splitlines(keepends=True):
    match = section_re.match(line.rstrip('\r\n'))
    if match:
        flush_section()
        current = match.group(1).strip().upper()
        if current in sections_present:
            raise SystemExit('Powtorzona sekcja w config.ini: ' + current)
        sections_present.add(current)
        seen = set()
    elif current is not None:
        match_key = key_re.match(line)
        if match_key and not line.lstrip().startswith(('#', ';')):
            key = match_key.group(1).strip().casefold()
            if current == 'SETTINGS' and key in obsolete_keys:
                removed.add(key)
                continue
            seen.add(key)
            if (current == 'SETTINGS' and key == 'smart_anti_onoff'
                    and disable_old_simulation):
                # Keep the original key spelling, delimiter and indentation.
                whitespace = re.match(r'[ \t]*', line[match_key.end():]).group(0)
                ending = '\r\n' if line.endswith('\r\n') else '\n' if line.endswith('\n') else ''
                line = line[:match_key.end()] + whitespace + '0' + ending
    result.append(line)
flush_section()
missing_sections = set(entries) - sections_present
# MAIN and SETTINGS are fundamental for beta1. Optional sections may not
# exist on older installations; create them without changing existing fields.
fundamental = {'MAIN', 'SETTINGS'}
if fundamental & missing_sections:
    raise SystemExit('Brak podstawowej sekcji config.ini: ' + ', '.join(sorted(fundamental & missing_sections)))
for section_name in ('HOMEASSISTANT', 'MQTT', 'ENERGY'):
    if section_name in missing_sections:
        if result and not result[-1].endswith(('\r', '\n')):
            result.append(newline)
        result.append(newline + '[{}]'.format(section_name) + newline)
        for key, default in entries[section_name].items():
            result.append('{} = {}{}'.format(key, default, newline))
            added.append('{}.{}'.format(section_name, key))

# Fail early for invalid pre-existing options (e.g. invalid HA source settings),
# without changing valid user values.
import configparser
try:
    candidate = configparser.ConfigParser(interpolation=None)
    candidate.read_string(''.join(result))
except configparser.Error as exc:
    raise SystemExit('Niepoprawny config.ini: ' + str(exc))
energy_values = {k: candidate.get('ENERGY', k, fallback='') for k in entries['ENERGY']}
# In this migration, only syntax and basic options are checked; runtime
# validates effective options on the first load.
if energy_values['mode'] not in ('estimate', 'ha'):
    raise SystemExit('Nieprawidlowy tryb ENERGY.mode: ' + energy_values['mode'])

with open(target, 'w', encoding='utf-8', newline='') as fh:
    fh.write(''.join(result))
if disable_old_simulation:
    print('Smart byl w symulacji: pozostaje wylaczony. Wlacz Smart Anty On-Off w ustawieniach, aby sterowal pompa.')
PY

# 4. Dopiero teraz zatrzymaj usluge, utworz kopie i podmien pliki.
mkdir -p "$BACKUP_DIR"
chmod 0700 "$BACKUP_DIR"
BACKUP="$BACKUP_DIR/HaierPi_przed_1.5_$(date +%Y%m%d_%H%M%S)_$$.tar.gz"
msg "Tworze kopie zapasowa..."
if [[ "$WEB_UPDATE" == 1 ]]; then
    # An idle permit must still be valid AFTER extraction and configuration
    # preparation, immediately before stopping the existing service.
    "$PYTHON" -I -B - "${HAIERPI_UPDATE_TOKEN:-}" <<'PY_IDLE_PERMIT'
import json, re, sys, time
from pathlib import Path
try:
    token = sys.argv[1]
    path = Path('/run/nanohpi-update/permit.json')
    if path.is_symlink() or path.stat().st_size > 1024:
        raise ValueError()
    permit = json.loads(path.read_text())
    boot = Path('/proc/sys/kernel/random/boot_id').read_text().strip()
    assert re.fullmatch(r'[0-9a-f]{32}', token) and permit['token'] == token
    assert permit['boot'] == boot and 0 <= time.monotonic() - permit['monotonic'] <= 5
except (OSError, ValueError, TypeError, KeyError, AssertionError):
    raise SystemExit('Pompa nie jest w potwierdzonym postoju. Aktualizacja przerwana przed zatrzymaniem uslugi.')
PY_IDLE_PERMIT
fi
STOPPED=1
"$SYSTEMCTL" stop "$SERVICE"
# Do not overwrite a setting changed after the migration snapshot was read.
[[ "$(sha256sum "$CONFIG")" == "$CONFIG_BEFORE_HASH" ]] || fail "Konfiguracja zmienila sie podczas przygotowania aktualizacji. Sprobuj ponownie."
# Never start a new release with a restore staged while downloading.
[[ ! -e "$BASE_DIR/.backups/pending.hpi" && ! -L "$BASE_DIR/.backups/pending.hpi" ]] || fail "Najpierw zakoncz lub anuluj przywracanie kopii."
tar -czf "$BACKUP" -C "${ROOT}/opt" haier config.ini
tar -tzf "$BACKUP" >/dev/null || fail "Nie mozna odczytac kopii zapasowej."

if [[ -f "$DROPIN" ]]; then
    OLD_DROPIN=1
    cp -a "$DROPIN" "$WORK_DIR/previous-dropin.conf"
fi

# Trwale metadane do pozniejszego rollback (poprzednio drop-in byl tylko w tmp).
"$PYTHON" - "$BACKUP" "$DROPIN" <<'PY_ROLLBACK_METADATA'
import base64
import hashlib
import json
from pathlib import Path
import sys
archive, dropin = map(Path, sys.argv[1:])
if dropin.is_symlink() or (dropin.exists() and not dropin.is_file()):
    raise SystemExit('Nietypowy plik ustawien systemd: ' + str(dropin))
h = hashlib.sha256()
with archive.open('rb') as f:
    for block in iter(lambda: f.read(1024 * 1024), b''):
        h.update(block)
meta = {'schema': 1, 'archive_sha256': h.hexdigest(),
        'dropin_b64': base64.b64encode(dropin.read_bytes()).decode('ascii') if dropin.exists() else None}
with Path(str(archive) + '.systemd.json').open('x', encoding='utf-8') as f:
    json.dump(meta, f)
    f.write('\n')
PY_ROLLBACK_METADATA

msg "Instaluje aktualizacje..."
CHANGED=1
rm -rf -- "$BASE_DIR/HPi"
cp -a "$STAGE/HPi" "$BASE_DIR/HPi"
# main.py imports the local package first when present. Keep both copies in sync.
rm -rf -- "$PYHAIER_DIR" "$BASE_DIR/PyHaier"
cp -a "$STAGE/PyHaier" "$PYHAIER_DIR"
cp -a "$STAGE/PyHaier" "$BASE_DIR/PyHaier"
# Check the actual runtime import, not the directory from which bash was invoked.
check_pyhaier='import PyHaier, pathlib, sys; assert pathlib.Path(PyHaier.__file__).resolve().parent == pathlib.Path(sys.argv[1]).resolve(); assert PyHaier.GetTao([0]*12 + [4095] + [0]*9) == -0.1; assert PyHaier.GetFanRpm([0,0,0,24,34*256]+[0]*17) == [600.0,850.0]; assert PyHaier.GetFanRpm([0]*22) == [0.0,0.0]; assert PyHaier.GetDHWMax([0xDD05,0x3C1E,0,0xDD01,0xDD63,0x541E]) == 49.5; assert PyHaier.SetDHWCompensation([0xDD05,0x3C1E,0,0xDD01,0xDD63,0x541E], 1.0) == [0x0005,0x3C1E,0,1,0x0463,0x5420]; assert PyHaier.SetState([0xDD05,0x3C1E,0,0xDD01,0xDD63,0x541E], "on")[0] == 0x0105; assert PyHaier.SetDHWMax([0xDD05,0x3C1E,0,0xDD01,0xDD64,0x541E], 49.5) == [0x0005,0x3C1E,0,1,0x0163,0x541E]; assert PyHaier.GetCompInfo([0,0,80,45*256,0,0,0,0,0,0,0,0,0,0,250,0x0A55]+[0]*6) == [80,45,2.0,340,25.0]'
( cd -- "$BASE_DIR" && "$PYTHON" -B -c "$check_pyhaier" "$BASE_DIR/PyHaier" )
"$PYTHON" -I -B -c "$check_pyhaier" "$PYHAIER_DIR"
rm -rf -- "$BASE_DIR/static" "$BASE_DIR/templates"
cp -a "$STAGE/static" "$BASE_DIR/static"
cp -a "$STAGE/templates" "$BASE_DIR/templates"
install -m 0644 "$STAGE/main.py" "$BASE_DIR/main.py"
install -m 0644 "$STAGE/haierpi_maintenance.py" "$BASE_DIR/haierpi_maintenance.py"
install -m 0644 "$STAGE/haierpi_diagnostics.py" "$BASE_DIR/haierpi_diagnostics.py"
install -m 0644 "$STAGE/smart_anti_onoff.py" "$BASE_DIR/smart_anti_onoff.py"
install -m 0644 "$STAGE/smart_anti_drive.py" "$BASE_DIR/smart_anti_drive.py"
install -m 0644 "$STAGE/smart_anti_adapter.py" "$BASE_DIR/smart_anti_adapter.py"
install -m 0644 "$STAGE/compressor_cycles.py" "$BASE_DIR/compressor_cycles.py"
install -m 0644 "$STAGE/energy_meter.py" "$BASE_DIR/energy_meter.py"
install -m 0644 "$STAGE/haierpi_energy.py" "$BASE_DIR/haierpi_energy.py"
install -m 0644 "$STAGE/haierpi_csv_export.py" "$BASE_DIR/haierpi_csv_export.py"
install -m 0644 "$STAGE/smart_advisor.py" "$BASE_DIR/smart_advisor.py"
install -m 0644 "$STAGE/weather_advisor.py" "$BASE_DIR/weather_advisor.py"
install -m 0644 "$STAGE/haierpi_reference.py" "$BASE_DIR/haierpi_reference.py"
install -m 0644 "$STAGE/haierpi_storage.py" "$BASE_DIR/haierpi_storage.py"
install -m 0644 "$STAGE/haierpi_update.py" "$BASE_DIR/haierpi_update.py"
install -m 0600 "$WORK_DIR/config.ini" "$CONFIG"
chown root:root "$BASE_DIR/main.py" "$BASE_DIR/haierpi_maintenance.py" "$BASE_DIR/haierpi_diagnostics.py" "$BASE_DIR/smart_anti_onoff.py" "$BASE_DIR/smart_anti_drive.py" "$BASE_DIR/smart_anti_adapter.py" "$BASE_DIR/compressor_cycles.py" "$BASE_DIR/energy_meter.py" "$BASE_DIR/haierpi_energy.py" "$BASE_DIR/haierpi_csv_export.py" "$BASE_DIR/smart_advisor.py" "$BASE_DIR/weather_advisor.py" "$BASE_DIR/haierpi_reference.py" "$BASE_DIR/haierpi_storage.py" "$BASE_DIR/haierpi_update.py" "$CONFIG"

# Porzadki w katalogu runtime - bez naruszania env, HPi, bin, users i harmonogramow.
rm -rf -- "$BASE_DIR/docs" "$BASE_DIR/tests" "$BASE_DIR/__pycache__"
# Zachowujemy lokalna diagnostyke w tools/ z pelnego instalatora.

mkdir -p "$(dirname "$DROPIN")"
UPDATED_DROPIN=1
cat > "$DROPIN" <<'EOF'
[Unit]
Description=NanoHPi 1.5 beta1 - heat-pump controller

[Service]
SyslogIdentifier=HaierPi
# Volatile local startup status; removed by systemd on service stop.
RuntimeDirectory=nanohpi-startup
RuntimeDirectoryMode=0750
EOF
chmod 0644 "$DROPIN"
"$SYSTEMCTL" daemon-reload
if [[ "$DEFER_START" == 0 ]]; then
    "$SYSTEMCTL" enable "$SERVICE" >/dev/null
    "$SYSTEMCTL" start "$SERVICE"
    sleep 3
    "$SYSTEMCTL" is-active --quiet "$SERVICE" || fail "Usluga nie uruchomila sie poprawnie."
else
    [[ "$("$SYSTEMCTL" is-active "$SERVICE" || true)" == inactive ]] || fail "Usluga nie jest zatrzymana."
    [[ "$("$SYSTEMCTL" is-enabled "$SERVICE" || true)" == disabled ]] || fail "Autostart nie jest wylaczony."
fi

DESCRIPTION="$("$SYSTEMCTL" show "$SERVICE" -p Description 2>/dev/null || true)"
DESCRIPTION="${DESCRIPTION#Description=}"
if [[ "$DESCRIPTION" != 'NanoHPi 1.5 beta1 - heat-pump controller' ]]; then
    fail "systemd nie przyjal nowej nazwy uslugi (Description=$DESCRIPTION)."
fi

# Before committing, require a current supervisor heartbeat and HTTP response
# from the new process. A failure here triggers the existing rollback trap.
# Full UART/MQTT readiness is checked separately after commit; a disconnected
# heat pump alone is not a reason to roll back a working web application.
if [[ "$DEFER_START" == 0 && -z "$ROOT" ]]; then
    msg 'Sprawdzam start aplikacji przed zatwierdzeniem aktualizacji...'
    ( cd -- "$BASE_DIR" && "$PYTHON" -B -u - "$SYSTEMCTL" "$SERVICE" "/run/nanohpi-startup/health.json" "$CONFIG" <<'PY_APP_READY'
import sys
from pathlib import Path
from haierpi_update import wait_application_ready
if not wait_application_ready(sys.argv[1], sys.argv[2], Path(sys.argv[3]), sys.argv[4]):
    raise SystemExit(1)
PY_APP_READY
    ) || fail "Nowa aplikacja nie uruchomila sie poprawnie."
fi

# Rotacja tylko po potwierdzonym starcie uslugi i udanej aktualizacji.
# Nadal trzymamy wspolna blokade operacji (fd 9). Nie usuwamy kopii
# w trybie odroczonym, w ktorym nowa usluga nie zostala jeszcze sprawdzona.
STOPPED=0
CHANGED=0
INSTALL_COMMITTED=1
if [[ "$DEFER_START" == 0 ]]; then
    if ! "$PYTHON" - "$BACKUP_DIR" "$BACKUP" <<'PY_BACKUP_ROTATION'
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys

folder, current = map(Path, sys.argv[1:])
pattern = re.compile(r'HaierPi_przed_(?:1\.5|rollback)_\d{8}_\d{6}(?:_\d+)?\.tar\.gz')


def trusted_file(path):
    info = path.lstat()
    return (stat.S_ISREG(info.st_mode) and info.st_uid == os.geteuid()
            and not info.st_mode & 0o022)


def metadata(path):
    return path.with_name(path.name + '.systemd.json')


if (folder.is_symlink() or not folder.is_dir()
        or folder.stat().st_uid != os.geteuid() or folder.stat().st_mode & 0o022):
    raise SystemExit('Pominieto rotacje: nietypowy katalog kopii.')
if (current.parent != folder or not pattern.fullmatch(current.name)
        or not trusted_file(current) or not trusted_file(metadata(current))):
    raise SystemExit('Pominieto rotacje: brak bezpiecznej nowej kopii z metadanymi.')

candidates = []
for path in folder.iterdir():
    if not pattern.fullmatch(path.name):
        continue
    if not trusted_file(path):
        print('Pominieto nietypowa kopie: ' + path.name, flush=True)
        continue
    side = metadata(path)
    if (side.exists() or side.is_symlink()) and not trusted_file(side):
        print('Pominieto kopie z nietypowymi metadanymi: ' + path.name, flush=True)
        continue
    candidates.append((path.stat().st_mtime_ns, path.name, path))

# Biezaca kopia jest zawsze chroniona, takze po zmianie zegara systemowego.
previous = sorted((item for item in candidates if item[2] != current), reverse=True)
keep = {current}
if previous:
    second = previous[0][2]
    keep.add(second)
    if len(previous) > 1:
        # Sprawdz druga zachowywana kopie, zanim skasujesz starsze.
        try:
            side = metadata(second)
            if side.exists():
                meta = json.loads(side.read_text(encoding='utf-8'))
                digest = hashlib.sha256()
                with second.open('rb') as stream:
                    for block in iter(lambda: stream.read(1024 * 1024), b''):
                        digest.update(block)
                if meta.get('schema') != 1 or meta.get('archive_sha256') != digest.hexdigest():
                    raise ValueError('niezgodna suma SHA-256')
            subprocess.run(['tar', '-tzf', str(second)], stdout=subprocess.DEVNULL, check=True)
        except (OSError, ValueError, subprocess.CalledProcessError) as exc:
            raise SystemExit('Pominieto rotacje: nie mozna zweryfikowac drugiej kopii {}: {}'.format(second.name, exc))
removed = 0
freed = 0
errors = 0
for _, _, path in previous[1:]:
    try:
        side = metadata(path)
        # Ponowna kontrola przed usunieciem, bez podazania za symlinkami.
        if not trusted_file(path) or ((side.exists() or side.is_symlink()) and not trusted_file(side)):
            raise ValueError('zmieniony typ lub uprawnienia pliku')
        size = path.stat().st_size
        path.unlink()
        removed += 1
        freed += size
        if side.exists():
            size = side.stat().st_size
            side.unlink()
            freed += size
    except (OSError, ValueError) as exc:
        errors += 1
        print('UWAGA: rotacja {}: {}'.format(path.name, exc), flush=True)
if errors:
    raise SystemExit(1)
PY_BACKUP_ROTATION
    then
        msg 'UWAGA: Nie udalo sie zakonczyc rotacji kopii. Aktualizacja pozostaje zainstalowana.'
    fi
fi
# System-wide SD optimisation, separate from the application transaction.
# Runtime journal is intentionally volatile; old persistent logs are untouched.
configure_journal_ram() {
    local folder="${ROOT}/etc/systemd/journald.conf.d"
    local target="$folder/zz-nanohpi-volatile.conf"
    local temp
    if [[ "$JOURNAL_RAM" == 0 ]]; then
        return 0
    fi
    if [[ -e "$target" || -L "$target" ]]; then
        return 0
    fi
    mkdir -p -- "$folder" || return 1
    temp=$(mktemp "$folder/.nanohpi-volatile.XXXXXXXX") || return 1
    if ! cat > "$temp" <<'JOURNAL_CONFIG'
# NanoHPi: limit SD writes. Runtime logs disappear after reboot.
[Journal]
Storage=volatile
RuntimeMaxUse=16M
RuntimeMaxFileSize=2M
RuntimeKeepFree=16M
JOURNAL_CONFIG
    then rm -f -- "$temp"; return 1; fi
    if ! chmod 0644 "$temp" || ! ln -- "$temp" "$target"; then
        rm -f -- "$temp"; return 1
    fi
    rm -f -- "$temp" || true
    if [[ "$DEFER_START" == 1 || -n "$ROOT" ]]; then
        return 0
    fi
    if "$SYSTEMCTL" restart systemd-journald.service && "$SYSTEMCTL" is-active --quiet systemd-journald.service; then
        :
    else
        rm -f -- "$target"
        "$SYSTEMCTL" restart systemd-journald.service || true
        return 1
    fi
}
if ! configure_journal_ram; then
    msg 'UWAGA: Nie udalo sie wlaczyc Journald RAM. Aktualizacja NanoHPi pozostaje zainstalowana.'
fi
if [[ "$DEFER_START" == 0 ]]; then
    # Verify a current process snapshot rather than merely systemd active.
    # The helper only reads /run and tests the local web listener. Do not
    # roll back or restart on a UART outage: the existing recovery owns it.
    if ( cd -- "$BASE_DIR" && "$PYTHON" -B -u - "$SYSTEMCTL" "$SERVICE" "${ROOT}/run/nanohpi-startup/health.json" "$CONFIG" <<'PY_STARTUP_HEALTH'
import sys
from pathlib import Path
from haierpi_diagnostics import wait_startup_health
try:
    result = wait_startup_health(*sys.argv[1:])
finally:
    for path in (Path(sys.argv[3]).with_name('request'), Path(sys.argv[3])):
        try:
            path.unlink()
        except OSError:
            pass
raise SystemExit(result)
PY_STARTUP_HEALTH
    ); then
        :
    else
        rc=$?
        exit "$rc"
    fi
else
    msg 'Aktualizacja zakonczona. Uruchom ponownie DietPi.'
    msg 'Usluga i komunikacja: do sprawdzenia po restarcie.'
fi

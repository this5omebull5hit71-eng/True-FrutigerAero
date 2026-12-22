#!/bin/bash
# Pone a Darwin (Gaster) en el menú de GRUB (pide la contraseña). Se ve al encender.
#   ./instalar.sh          instala o actualiza       ./instalar.sh volver    lo quita
# No rehace grub.cfg: solo le añade el tema entre dos marcas. Rehacerlo con otra versión de GRUB que la que
# arranca el equipo puede fallar. Tras un grub-mkconfig, repetir esto (los nombres del menú vuelven al inglés).
set -e
raiz=${RAIZ:-}
# /boot solo lo puede leer root: todo el script corre como root
if [ -z "$raiz" ] && [ "$(id -u)" != 0 ]; then exec sudo -- bash "$(realpath "$0")" "$@"; fi
aqui=$(cd "$(dirname "$0")" && pwd)
g=$raiz/boot/grub; cfg=$g/grub.cfg; def=$raiz/etc/default/grub; tema=/boot/grub/themes/darwin/theme.txt
ini='### TEMA DARWIN (grub/instalar.sh) ###'; fin='### FIN TEMA DARWIN ###'
[ -s "$cfg" ] && [ -f "$def" ] || { echo "No encuentro $cfg o $def. No he tocado nada."; exit 1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# Quita las marcas y devuelve los nombres originales
limpio() {
    awk -v i="$ini" -v f="$fin" '$0==i{q=1} !q{print} $0==f{q=0}' "$cfg" |
    sed -E "/^[[:space:]]*(submenu|menuentry) '/{s/'Opciones avanzadas para ([^']*)'/'Advanced options for \1'/;s/^([^']*'[^']*), con Linux /\1, with Linux /;s/'Configuración UEFI'/'UEFI Firmware Settings'/}"
}
# Cambia grub.cfg solo si GRUB lo entiende. Primero se escribe al lado y luego se pone en su sitio de una vez.
pon() {
    grub-script-check "$1" || { echo "La configuración nueva no es válida. No he tocado nada."; exit 1; }
    [ "$(grep -cE "^[[:space:]]*(menuentry|submenu) " "$1")" = "$(grep -cE "^[[:space:]]*(menuentry|submenu) " "$cfg")" ] || { echo "Falta alguna entrada del menú. No he tocado nada."; exit 1; }
    cp "$1" "$cfg.nuevo"; sync; cmp -s "$1" "$cfg.nuevo" || { rm -f "$cfg.nuevo"; echo "No se pudo escribir en $g."; exit 1; }
    mv -f "$cfg.nuevo" "$cfg"; sync
}
limpio > "$t/base"
if [ "$1" = volver ]; then
    pon "$t/base"; sed -i '\#^GRUB_THEME="\{0,1\}'"$tema"'#d' "$def"; rm -rf "$g/themes/darwin"
    echo "Listo: GRUB vuelve a como estaba."; exit
fi
for f in theme.txt fondo.png elegido_w.png darwin-25.pf2 darwin-18.pf2; do [ -s "$aqui/darwin/$f" ] || { echo "Falta $f"; exit 1; }; done
corte='### END /etc/grub.d/00_header ###'
grep -qxF "$corte" "$t/base" && grep -q 'terminal_output gfxterm' "$t/base" || { echo "Tu grub.cfg no usa el modo gráfico habitual. No he tocado nada."; exit 1; }
if grep -qE '^GRUB_THEME=' "$def" && ! grep -qF "$tema" "$def"; then echo "Ya hay otro tema en $def (GRUB_THEME). Quítalo primero. No he tocado nada."; exit 1; fi
cat > "$t/bloque" <<FIN
$ini
if [ -f \$prefix/themes/darwin/theme.txt ]; then
  insmod png
  insmod gfxmenu
  loadfont \$prefix/themes/darwin/darwin-25.pf2
  loadfont \$prefix/themes/darwin/darwin-18.pf2
  set theme=\$prefix/themes/darwin/theme.txt
  export theme
fi
$fin
FIN
awk -v c="$corte" -v b="$t/bloque" '$0==c{while((getline l < b)>0)print l} {print}' "$t/base" |
sed -E "/^[[:space:]]*(submenu|menuentry) '/{s/'Advanced options for ([^']*)'/'Opciones avanzadas para \1'/;s/^([^']*'[^']*), with Linux /\1, con Linux /;s/'UEFI Firmware Settings'/'Configuración UEFI'/}" > "$t/nuevo"
grub-script-check "$t/nuevo" || { echo "La configuración no es válida. No he tocado nada."; exit 1; }
# Respaldo de la primera vez, por si hiciera falta a mano
[ -e "$cfg.antes-darwin" ] || cp "$cfg" "$cfg.antes-darwin"
[ -e "$def.antes-darwin" ] || cp "$def" "$def.antes-darwin"
rm -rf "$g/themes/darwin.nuevo"; mkdir -p "$g/themes/darwin.nuevo"
cp "$aqui"/darwin/* "$g/themes/darwin.nuevo/"; rm -rf "$g/themes/darwin"; mv "$g/themes/darwin.nuevo" "$g/themes/darwin"
pon "$t/nuevo"
grep -qF "$tema" "$def" || echo "GRUB_THEME=\"$tema\"" >> "$def"     # para que un grub-mkconfig futuro lo conserve
echo "Listo. Lo verás la próxima vez que enciendas o reinicies. Para quitarlo: $aqui/instalar.sh volver"

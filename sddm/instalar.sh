#!/bin/bash
# Pone la pantalla de inicio propia en SDDM (pide la contraseña). Se ve al apagar, reiniciar o cerrar sesión.
#   ./instalar.sh          instala o actualiza       ./instalar.sh volver    regresa al tema de antes
# SDDM no puede leer la carpeta personal: por eso se copia. Tras cambiar algo en el repo, repetirlo.
set -e
aqui=$(cd "$(dirname "$0")" && pwd)
raiz=${RAIZ:-}; temas=$raiz/usr/share/sddm/themes; conf=$raiz/etc/sddm.conf.d/theme.conf; antes=$raiz/etc/sddm-tema-anterior.conf
s=sudo; [ -n "$raiz" ] && s=
# El respaldo va fuera de sddm.conf.d: SDDM lee todos los archivos de esa carpeta, se llamen como se llamen, y gana el último.
if [ -f "$conf.antes" ]; then $s mv "$conf.antes" "$antes"; fi
# El tema que SDDM va a usar de verdad, leyendo en su mismo orden.
elegido() { cat "$raiz"/usr/lib/sddm/sddm.conf.d/* "$raiz"/etc/sddm.conf.d/* "$raiz"/etc/sddm.conf 2>/dev/null | grep '^Current=' | tail -n 1 | cut -d= -f2; }
if [ "$1" = volver ]; then
    [ -f "$antes" ] || { echo "No hay tema anterior guardado."; exit 1; }
    $s cp "$antes" "$conf"; echo "Listo: vuelve $(elegido)."; exit
fi
for f in Main.qml metadata.desktop shaders/darwin.frag.qsb assets/logo.png; do [ -f "$aqui/true-frutiger/$f" ] || { echo "Falta $f"; exit 1; }; done
$s mkdir -p "$temas" "$(dirname "$conf")"
if [ -f "$conf" ] && ! grep -q '^Current=true-frutiger$' "$conf"; then $s cp "$conf" "$antes"; fi
$s rm -rf "$temas/true-frutiger"
$s cp -r --no-preserve=mode,ownership "$aqui/true-frutiger" "$temas/true-frutiger"
printf '[Theme]\nCurrent=true-frutiger\n' | $s tee "$conf" >/dev/null
[ "$(elegido)" = true-frutiger ] || { echo "Copiada, pero otro archivo de configuración elige el tema '$(elegido)':"; grep -ls '^Current=' "$raiz"/etc/sddm.conf.d/* "$raiz"/etc/sddm.conf; exit 1; }
echo "Listo. La verás al reiniciar o cerrar sesión. Para regresar a la de antes: $aqui/instalar.sh volver"

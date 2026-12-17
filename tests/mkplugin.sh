#!/bin/bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$repo/mkplugin.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir bin
cat > bin/curl <<'EOF'
#!/bin/bash
case ${*: -1} in
    */velocity-api/maven-metadata.xml)
        if [[ ${NETWORK_FAIL:-} ]]; then
            printf 'curl: conexión fallida\n' >&2
            exit 7
        fi
        printf '<release>3.4.0-SNAPSHOT</release>\n'
        ;;
    *) exit 99 ;;
esac
EOF
printf '#!/bin/bash\nexit 0\n' > bin/gradle
chmod +x bin/curl bin/gradle
export PATH="$work/bin:$PATH" TERM=xterm-256color
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=author@example.test
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=committer@example.test

if /bin/bash "$script" MissingVersion maven </dev/null >output 2>&1; then exit 1; fi
grep -Fq 'Falta --minecraft' output
[[ ! -e MissingVersion ]]

if NETWORK_FAIL=1 /bin/bash "$script" Offline velocity </dev/null >output 2>&1; then exit 1; fi
grep -Fq '[X] Resolver versiones: No se pudo consultar Velocity API.' output
grep -Fq '[-] Generar archivos (omitido)' output
[[ ! -e Offline ]]

mkdir hooks
printf '#!/bin/bash\necho commit rechazado >&2\nexit 1\n' > hooks/pre-commit
chmod +x hooks/pre-commit
if GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0="$work/hooks" \
    /bin/bash "$script" Partial velocity </dev/null >output 2>&1; then exit 1; fi
grep -Fq '[OK] Archivos generados' output
grep -Fq '[X] Preparar Git: Archivos generados, pero Git no se preparó por completo.' output
grep -Fq 'commit rechazado' output
if grep -Eq 'Proyecto creado|Siguiente paso' output || grep -Fq $'\033' output; then exit 1; fi
[[ -f Partial/src/main/java/com/spectrasonic/Partial/Main.java ]]

prefix="$work/install prefix"
make -s -C "$repo" install PREFIX="$prefix"
"$prefix/bin/mkplugin" VelocityFixture velocity </dev/null >output 2>&1
grep -Fq '[OK] Git preparado' output
grep -Fq 'API de Velocity: 3.4.0-SNAPSHOT' output
[[ $(git -C VelocityFixture branch --show-current) == dev ]]
printf '%s\n' 'OK: argumentos sin TTY, fallo de red, fallo de Git y generación Velocity desde la instalación.'

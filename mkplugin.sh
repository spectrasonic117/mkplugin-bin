#!/bin/bash

ACCENT= GREEN= YELLOW= RED= RESET=
interactive=false
live=false
icons=('[OK]' '[X]' '[!]' '[-]')
frames=('-' '\' '|' '/')
filled='############'
empty='------------'
badge='::'
separator='|'
if [[ -t 0 && -t 1 ]]; then
    interactive=true
    if [[ -n ${TERM:-} && $TERM != dumb ]]; then
        if [[ -z ${NO_COLOR:-} ]]; then
            ACCENT=$'\033[1;36m' GREEN=$'\033[32m' YELLOW=$'\033[33m' RED=$'\033[31m' RESET=$'\033[0m'
        fi
        columns=$(tput cols 2>/dev/null)
        if [[ $columns =~ ^[0-9]+$ ]] && (( columns >= 56 )); then
            live=true
        fi
        case ${LC_ALL:-${LC_CTYPE:-${LANG:-C}}} in
            *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*)
                icons=('✓' '✗' '!' '–')
                frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
                filled='━━━━━━━━━━━━'
                empty='────────────'
                badge='◆'
                separator='·'
                ;;
        esac
    fi
fi
colors=("$GREEN" "$RED" "$YELLOW" '')
stages=('Validar entorno' 'Resolver versiones' 'Generar archivos' 'Preparar Git')
done_labels=('Entorno validado' 'Versiones resueltas' 'Archivos generados' 'Git preparado')
completed=0
spinner_pid=
project_created=false
warnings=()

status() {
    printf '%s%s%s %s\n' "${colors[$1]}" "${icons[$1]}" "$RESET" "$2"
}

progress() {
    local count=$((completed * 12 / ${#stages[@]}))
    printf '%s%s%s%s %d/%d' "$ACCENT" "${filled:0:count}" "$RESET" "${empty:count}" "$completed" "${#stages[@]}"
}

animate_stage() {
    local frame=0 bar
    bar=$(progress)
    sleep 0.15
    while :; do
        printf '\r\033[K%s  %s%s%s %s' "$bar" "$ACCENT" "${frames[frame]}" "$RESET" "${stages[completed]}"
        frame=$(( (frame + 1) % ${#frames[@]} ))
        sleep 0.12
    done
}

start_stage() {
    if $live; then
        animate_stage &
        spinner_pid=$!
    elif (( completed == 1 )); then
        printf '[..] %s...\n' "${stages[completed]}"
    fi
}

stop_spinner() {
    if [[ -n $spinner_pid ]]; then
        kill "$spinner_pid" 2>/dev/null
        wait "$spinner_pid" 2>/dev/null
        spinner_pid=
        printf '\r\033[K'
    fi
}

finish_stage() {
    local warning
    stop_spinner
    status 0 "${done_labels[completed]}"
    completed=$((completed + 1))
    for warning in "${warnings[@]}"; do
        status 2 "$warning" >&2
    done
    warnings=()
}

show_partial_path() {
    if $project_created; then
        printf 'Archivos conservados en: %s\n' "$PROJECT_DIR" >&2
    fi
}

fail_stage() {
    local i
    stop_spinner
    status 1 "${stages[completed]}: $1" >&2
    for ((i = completed + 1; i < ${#stages[@]}; i++)); do
        status 3 "${stages[i]} (omitido)"
    done
    show_partial_path
    exit 1
}

cancel() {
    stop_spinner
    status 1 'Generación cancelada.' >&2
    show_partial_path
    exit "$1"
}

trap stop_spinner EXIT
trap 'cancel 130' INT
trap 'cancel 143' TERM

usage() {
    printf '%s\n' 'Uso: mkplugin [<nombre> [maven|gradle|velocity]] [--minecraft <versión>]' \
        '  maven o gradle: proyecto Paper. --minecraft elige la versión sin abrir el menú.' \
        '  velocity: proyecto Velocity con Gradle. No requiere --minecraft.'
}

usage_error() {
    status 1 "$1" >&2
    usage >&2
    exit 2
}

select_with_arrows() {
    local options=("$@")
    local count=$# height=$(( $# + 1 )) key i
    choice=0
    while :; do
        for ((i = 0; i < count; i++)); do
            if (( i == choice )); then
                printf '%s> %s%s\n' "$ACCENT" "${options[i]}" "$RESET"
            else
                printf '  %s\n' "${options[i]}"
            fi
        done
        printf '  Flechas para mover, Enter para elegir\n'
        while :; do
            IFS= read -rsn1 key || cancel 1
            case $key in
                ''|$'\r')
                    printf '\033[%dA\r\033[J%s> %s%s\n' "$height" "$ACCENT" "${options[choice]}" "$RESET"
                    return
                    ;;
                $'\004') cancel 1 ;;
                $'\033')
                    IFS= read -rsn2 -t 1 key || continue
                    case $key in
                        '[A'|'OA') choice=$(( (choice + count - 1) % count )) ;;
                        '[B'|'OB') choice=$(( (choice + 1) % count )) ;;
                        *) continue ;;
                    esac
                    break
                    ;;
            esac
        done
        printf '\033[%dA\r\033[J' "$height"
    done
}

select_option() {
    local title=$1 answer i geometry rows width
    shift
    local options=("$@")
    printf '\n%s%s%s\n' "$ACCENT" "$title" "$RESET"
    if [[ -n ${TERM:-} && $TERM != dumb ]] && geometry=$(stty size 2>/dev/null); then
        read -r rows width <<< "$geometry"
        if (( width >= 40 && rows >= $# + 2 )); then
            select_with_arrows "$@"
            return
        fi
    fi
    for ((i = 0; i < ${#options[@]}; i++)); do
        printf '  %2d) %s\n' "$((i + 1))" "${options[i]}"
    done
    while :; do
        printf 'Elige una opción [1]: '
        IFS= read -r answer || cancel 1
        for ((i = 0; i < ${#options[@]}; i++)); do
            if [[ ${answer:-1} == "$((i + 1))" ]]; then
                choice=$i
                return
            fi
        done
        status 2 "Elige un número entre 1 y ${#options[@]}." >&2
    done
}

args=()
MINECRAFT_VERSION=
while (( $# )); do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --minecraft)
            [[ -n ${2:-} && $2 != -* && -z $MINECRAFT_VERSION ]] || usage_error 'Indica una sola versión con --minecraft.'
            MINECRAFT_VERSION=$2
            shift
            ;;
        -*) usage_error "Opción desconocida: $1." ;;
        *) args+=("$1") ;;
    esac
    shift
done
(( ${#args[@]} <= 2 )) || usage_error 'Demasiados argumentos.'
PROJECT_NAME=${args[0]:-}
COMPILER=${args[1]:-}
case $COMPILER in
    maven|gradle|velocity|'') ;;
    *) usage_error "Destino desconocido: $COMPILER." ;;
esac

if $interactive; then
    printf '\n%s%s mkplugin%s  %s  Taller de plugins\n\n' "$ACCENT" "$badge" "$RESET" "$separator"
fi
if [[ -z $PROJECT_NAME ]]; then
    $interactive || usage_error 'Falta el nombre del proyecto.'
    printf '%sNombre del proyecto:%s ' "$ACCENT" "$RESET"
    IFS= read -r PROJECT_NAME || cancel 1
fi
if ! [[ $PROJECT_NAME =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && $PROJECT_NAME != _ ]]; then
    usage_error 'Nombre no válido. Usa letras, números o guiones bajos, y empieza con una letra o un guion bajo.'
fi
PROJECT_DIR="$PWD/$PROJECT_NAME"
[[ ! -e $PROJECT_DIR && ! -L $PROJECT_DIR ]] || usage_error "El destino ya existe: $PROJECT_DIR."

if [[ -z $COMPILER ]]; then
    $interactive || usage_error 'Falta el destino: maven, gradle o velocity.'
    targets=(maven gradle velocity)
    select_option 'Destino del proyecto' "Paper $separator Maven" "Paper $separator Gradle" "Velocity $separator Gradle"
    COMPILER=${targets[choice]}
fi

BUILD_TOOL=$COMPILER
if [[ $COMPILER == velocity ]]; then
    [[ -z $MINECRAFT_VERSION ]] || usage_error 'Velocity no admite --minecraft.'
    BUILD_TOOL=gradle
    TARGET=Velocity
    JAVA_VERSION=25
else
    versions=(1.20.1 1.20.4 1.21.1 1.21.4 1.21.8 1.21.10 1.21.11 26.1.2 26.2 26.3)
    if [[ -z $MINECRAFT_VERSION ]]; then
        $interactive || usage_error 'Falta --minecraft <versión> para Paper.'
        select_option 'Versión de Minecraft (Paper)' "${versions[@]}"
        MINECRAFT_VERSION=${versions[choice]}
    fi
    for version in "${versions[@]}"; do
        [[ $MINECRAFT_VERSION == "$version" ]] && break
    done
    [[ $MINECRAFT_VERSION == "$version" ]] || usage_error "Versión no disponible: $MINECRAFT_VERSION. Opciones: ${versions[*]}."
    TARGET="Paper $MINECRAFT_VERSION"
    case $MINECRAFT_VERSION in
        26.*)
            API_VERSION=26 JAVA_VERSION=25
            if [[ $COMPILER == maven ]]; then
                PAPERAPI_VERSION="[$MINECRAFT_VERSION.build,)"
            else
                PAPERAPI_VERSION="$MINECRAFT_VERSION.build.+"
            fi
            ;;
        *)
            API_VERSION=${MINECRAFT_VERSION%.*} JAVA_VERSION=21
            PAPERAPI_VERSION="$MINECRAFT_VERSION-R0.1-SNAPSHOT"
            ;;
    esac
fi
printf '\n%s%s%s  %s  %s  %s  %s  %s  Java %s\n\n' \
    "$ACCENT" "$PROJECT_NAME" "$RESET" "$separator" "$TARGET" "$separator" "$BUILD_TOOL" "$separator" "$JAVA_VERSION"

PLUGIN_VERSION="1.0.0"
MAVEN_COMPILE_VERSION="3.14.0"
MAVEN_SHADOW_VERSION="3.6.1"
MAVEN_RESOURCES_VERSION="3.3.1"
AUTHOR="spectrasonic"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="$SCRIPT_DIR/templates"
SKILLS_DIR="$SCRIPT_DIR/skills"

[[ -d $TEMPLATES_DIR/$BUILD_TOOL ]] || fail_stage "No se encontraron plantillas en $TEMPLATES_DIR/$BUILD_TOOL. Ejecuta make install."
for tool in git curl; do
    command -v "$tool" >/dev/null 2>&1 || fail_stage "No se encontró $tool en PATH."
done
if [[ $BUILD_TOOL == gradle ]]; then
    command -v gradle >/dev/null 2>&1 || fail_stage 'No se encontró Gradle en PATH.'
fi
finish_stage

fetch_version() {
    local variable=$1 name=$2 url=$3 pattern=$4 cleanup=$5 page version
    if ! page=$(curl -fsSL --max-time 20 "$url" 2>&1); then
        version_error="No se pudo consultar $name. $page"
        return 1
    fi
    version=$(printf '%s\n' "$page" | grep -oE "$pattern" | head -n 1 | sed -E "$cleanup")
    if [[ -z $version ]]; then
        version_error="No se encontró una versión de $name en la respuesta."
        return 1
    fi
    printf -v "$variable" '%s' "$version"
}

start_stage
if [[ $COMPILER == velocity ]]; then
    fetch_version VELOCITY_API_VERSION 'Velocity API' \
        'https://repo.papermc.io/repository/maven-public/com/velocitypowered/velocity-api/maven-metadata.xml' \
        '<release>[^<]+</release>' 's|</?release>||g' || fail_stage "$version_error"
else
    central='https://central.sonatype.com/artifact'
    fetch_version MINIMESSAGE_VERSION MiniMessage "$central/net.kyori/adventure-text-minimessage" \
        'pkg:maven/net\.kyori/adventure-text-minimessage@[0-9]+\.[0-9]+\.[0-9]+' 's/.*@//' || fail_stage "$version_error"
    fetch_version LOMBOK_VERSION Lombok "$central/org.projectlombok/lombok" \
        'pkg:maven/org\.projectlombok/lombok@[0-9]+\.[0-9]+\.[0-9]+' 's/.*@//' || fail_stage "$version_error"
    fetch_version COMANDAPI_VERSION CommandAPI "$central/dev.jorel/commandapi" \
        'pkg:maven/dev\.jorel/commandapi@[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?' 's/.*@//' || fail_stage "$version_error"
    if [[ $COMPILER == gradle ]]; then
        GRADLE_SHADOW_VERSION= PAPERWEIGHT_VERSION=
        fetch_version GRADLE_SHADOW_VERSION 'Shadow' "$central/com.gradleup.shadow/shadow-gradle-plugin" \
            'pkg:maven/com\.gradleup\.shadow/shadow-gradle-plugin@[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?' 's/.*@//' || warnings+=("$version_error")
        fetch_version PAPERWEIGHT_VERSION 'Paperweight' 'https://plugins.gradle.org/plugin/io.papermc.paperweight.userdev' \
            'Version [0-9.]+-beta\.[0-9]+' 's/Version //' || warnings+=("$version_error")
    fi
fi
finish_stage

render() {
    local file=$1 name=$2 value=$3
    sed -i '' "s|\${$name}|$value|g" "$file"
}

# A standalone invocation lets errexit stop this stage on the first failed file operation.
generate_files() (
    set -e
    cd "$PROJECT_DIR"
    cp -a "$TEMPLATES_DIR/$BUILD_TOOL/." .

    if [[ $COMPILER == maven ]]; then
        cp "$TEMPLATES_DIR/pom-template.xml" pom.xml
        for name in AUTHOR PROJECT_NAME PLUGIN_VERSION JAVA_VERSION PAPERAPI_VERSION COMANDAPI_VERSION \
            LOMBOK_VERSION MINIMESSAGE_VERSION MAVEN_COMPILE_VERSION MAVEN_SHADOW_VERSION MAVEN_RESOURCES_VERSION; do
            render pom.xml "$name" "${!name}"
        done
    elif [[ $COMPILER == gradle ]]; then
        printf '%s\n' "org.gradle.caching=true
org.gradle.parallel=true
org.gradle.configuration-cache=true
org.gradle.daemon=true
org.gradle.jvmargs=-Xmx2g -XX:+UseG1GC -XX:MaxMetaspaceSize=512m

# Vars

version=1.0.0
group=com.spectrasonic
projectName=$PROJECT_NAME
javaVersion=$JAVA_VERSION

# Var Plugins
gradlePaperweight=$PAPERWEIGHT_VERSION
gradleShadow=$GRADLE_SHADOW_VERSION

# Dependencies Vars
minecraftVersion=$PAPERAPI_VERSION
CommandAPI=$COMANDAPI_VERSION
Lombok=$LOMBOK_VERSION
Minimessage=$MINIMESSAGE_VERSION" > gradle.properties
        cp "$TEMPLATES_DIR/build-template.gradle" build.gradle
    else
        rm -rf src
        mkdir -p "src/main/java/com/$AUTHOR/$PROJECT_NAME" src/main/resources
        printf 'version=%s\ngroup=com.%s\nprojectName=%s\njavaVersion=%s\nvelocityApiVersion=%s\n' \
            "$PLUGIN_VERSION" "$AUTHOR" "$PROJECT_NAME" "$JAVA_VERSION" "$VELOCITY_API_VERSION" > gradle.properties
        cp "$TEMPLATES_DIR/velocity-build-template.gradle" build.gradle
        PLUGIN_ID=$(printf '%s' "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_-]/-/g' | cut -c1-64)
        case "$PLUGIN_ID" in [a-z]*) ;; *) PLUGIN_ID="plugin-${PLUGIN_ID}" ;; esac
        main="src/main/java/com/$AUTHOR/$PROJECT_NAME/Main.java"
        cp "$TEMPLATES_DIR/VelocityMain-template.java" "$main"
        for name in AUTHOR PROJECT_NAME PLUGIN_ID PLUGIN_VERSION; do
            render "$main" "$name" "${!name}"
        done
        cp "$TEMPLATES_DIR/Velocity-AGENTS-template.md" AGENTS.md
        render AGENTS.md PROJECT_NAME "$PROJECT_NAME"
    fi

    if [[ $BUILD_TOOL == gradle ]]; then
        cp "$TEMPLATES_DIR/settings-template.gradle" settings.gradle
        render settings.gradle PROJECT_NAME "$PROJECT_NAME"
    fi

    if [[ $COMPILER != velocity ]]; then
        for skills_folder in .agents .claude; do
            if [[ -d $SKILLS_DIR/$skills_folder ]]; then
                cp -R "$SKILLS_DIR/$skills_folder" .
                find "$skills_folder" -name '.DS_Store' -type f -delete
            fi
        done
        resources=src/main/resources
        source="src/main/java/com/$AUTHOR/$PROJECT_NAME"
        mkdir -p "$resources" "$source"/{managers,commands,events,listeners,enums}
        cp "$TEMPLATES_DIR/plugin-template.yml" "$resources/plugin.yml"
        for name in PROJECT_NAME AUTHOR API_VERSION; do
            render "$resources/plugin.yml" "$name" "${!name}"
        done
        touch "$resources/config.yml"

        for class in Main managers/{CommandManager,EventManager,ConfigManager}; do
            cp "$TEMPLATES_DIR/${class##*/}-template.java" "$source/$class.java"
            render "$source/$class.java" AUTHOR "$AUTHOR"
            render "$source/$class.java" PROJECT_NAME "$PROJECT_NAME"
        done
    fi
)

start_stage
mkdir_error=$(mkdir "$PROJECT_DIR" 2>&1) || fail_stage "$mkdir_error"
project_created=true
files_output=$(generate_files 2>&1)
(( $? == 0 )) || fail_stage "$files_output"
if [[ $COMPILER != velocity ]]; then
    if agent_doc=$(curl -fsSL --max-time 20 \
        'https://gitlab.com/Spectrasonic/agents/-/raw/master/minecraft/papemc_plugin_agent-en.md' 2>&1) && [[ -n $agent_doc ]]; then
        agent_error=$({ printf '%s\n' "$agent_doc" > "$PROJECT_DIR/AGENTS.md"; } 2>&1) || warnings+=("No se pudo guardar AGENTS.md. $agent_error")
    else
        warnings+=("No se pudo descargar AGENTS.md. $agent_doc")
    fi
fi
finish_stage

start_stage
if ! git_output=$({
    cd "$PROJECT_DIR" && git init -q && git add . && git commit -qm '🌱 - Initial commit' &&
        { [[ $(git symbolic-ref --short HEAD) == dev ]] || git checkout -qb dev; }
} 2>&1); then
    fail_stage "Archivos generados, pero Git no se preparó por completo."$'\n'"$git_output"
fi
finish_stage
if $live; then
    progress
    printf '\n'
fi

printf '\n%sProyecto creado%s: %s\n' "$GREEN" "$RESET" "$PROJECT_DIR"
if [[ $COMPILER == velocity ]]; then
    printf 'API de Velocity: %s\n' "$VELOCITY_API_VERSION"
fi
if [[ $BUILD_TOOL == maven ]]; then
    next='mvn package'
else
    next='gradle build'
fi
printf 'Siguiente paso: cd %q && %s\n' "$PROJECT_DIR" "$next"

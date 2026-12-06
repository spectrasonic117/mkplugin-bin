#!/bin/bash


# === Colors ===
BLACK="$(tput setaf 0)"
RED="$(tput setaf 1)"
GREEN="$(tput setaf 2)"
YELLOW="$(tput setaf 3)"
BLUE="$(tput setaf 4)"
MAGENTA="$(tput setaf 5)"
CYAN="$(tput setaf 6)"
WHITE="$(tput setaf 7)"
RESET="$(tput sgr 0)"
# === Text styles ===
BOLD="$(tput bold)"
UNDERLINE="$(tput smul)"
ITALIC="$(tput sitm)"
INVERT="$(tput smso)"
# === Background colors ===
BBLACK="$(tput setab 0)"
BRED="$(tput setab 1)"
BGREEN="$(tput setab 2)"
BYELLOW="$(tput setab 3)"
BBLUE="$(tput setab 4)"
BMAGENTA="$(tput setab 5)"
BCYAN="$(tput setab 6)"
BWHITE="$(tput setab 7)"
BRESET="$(tput sgr 0)"

function select_option {
    local selected=0
    local options=("$@")
    local num_options=${#options[@]}

    # Ocultar cursor y configurar trap para restaurar
    tput civis
    trap 'tput cnorm; exit' INT TERM

    while true; do
        # Limpiar pantalla y mostrar opciones
        clear
        echo "${YELLOW}Use ↑/↓ para navegar, Enter para seleccionar:${RESET}"
        echo "${GREEN}Selecciona la versión de la API de PAPER:${RESET}"
        echo
        for i in "${!options[@]}"; do
            if [[ $i -eq $selected ]]; then
                echo "${GREEN}▶ ${options[$i]}${RESET}"
            else
                echo "  ${options[$i]}"
            fi
        done
        echo

        # Leer entrada del teclado
        read -rsn3 key 2>/dev/null

        case "$key" in
            $'\x1b[A')  # Flecha arriba
                ((selected--))
                ;;
            $'\x1b[B')  # Flecha abajo
                ((selected++))
                ;;
            "")  # Enter
                break
                ;;
        esac

        # Mantener selección dentro de límites
        if [[ $selected -lt 0 ]]; then selected=$((num_options - 1)); fi
        if [[ $selected -ge $num_options ]]; then selected=0; fi
    done

    # Restaurar cursor
    tput cnorm
    return $selected
}


printf "

$BLUE ███╗   ███╗██╗  ██╗██████╗ ██╗     ██╗   ██╗ ██████╗ ██╗███╗   ██╗
$BLUE ████╗ ████║██║ ██╔╝██╔══██╗██║     ██║   ██║██╔════╝ ██║████╗  ██║
$BLUE ██╔████╔██║█████╔╝ ██████╔╝██║     ██║   ██║██║  ███╗██║██╔██╗ ██║
$BLUE ██║╚██╔╝██║██╔═██╗ ██╔═══╝ ██║     ██║   ██║██║   ██║██║██║╚██╗██║
$BLUE ██║ ╚═╝ ██║██║  ██╗██║     ███████╗╚██████╔╝╚██████╔╝██║██║ ╚████║
$BLUE ╚═╝     ╚═╝╚═╝  ╚═╝╚═╝     ╚══════╝ ╚═════╝  ╚═════╝ ╚═╝╚═╝  ╚═══╝

$WHITE Developed by $RED Spectrasonic
$GREEN v1.1.5

"

# === Versions Variables ===
#
# Adventure-Text-Minimessage
echo "${YELLOW}Downloading Minimessage...${RESET}"
adventure_content=$(curl -s "https://central.sonatype.com/artifact/net.kyori/adventure-text-minimessage")
MINIMESSAGE_VERSION=$(echo "$adventure_content" | grep -oE 'pkg:maven/net\.kyori/adventure-text-minimessage@([0-9]+\.[0-9]+\.[0-9]+)' | sed 's/.*@//' | head -n 1)

# Lombok
echo "${YELLOW}Downloading Lombok...${RESET}"
lombok_content=$(curl -s "https://central.sonatype.com/artifact/org.projectlombok/lombok")
LOMBOK_VERSION=$(echo "$lombok_content" | grep -oE 'pkg:maven/org\.projectlombok/lombok@([0-9]+\.[0-9]+\.[0-9]+)' | sed 's/.*@//' | head -n 1)

# Shadow-Gradle-Plugin
echo "${YELLOW}Downloading Shadow-Gradle-Plugin...${RESET}"
shadow_gradle_content=$(curl -s "https://central.sonatype.com/artifact/com.gradleup.shadow/shadow-gradle-plugin")
GRADLE_SHADOW_VERSION=$(echo "$shadow_gradle_content" | grep -oE 'pkg:maven/com.gradleup.shadow/shadow-gradle-plugin@([0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9]+)?)' | sed 's/.*@//' | head -n 1)


echo "${YELLOW}Downloading Command-API...${RESET}"
commandapi_content=$(curl -s "https://central.sonatype.com/artifact/dev.jorel/commandapi")
COMANDAPI_VERSION=$(echo "$commandapi_content" | grep -oE 'pkg:maven/dev.jorel/commandapi@([0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9]+)?)' | sed 's/.*@//' | head -n 1)

PAPERWEIGHT_VERSION=$(curl -s https://plugins.gradle.org/plugin/io.papermc.paperweight.userdev | grep -o 'Version [0-9.]*-beta.[0-9]*' | head -n 1 | sed 's/Version //')
VELOCITY_API_VERSION=$(curl -fsSL "https://repo.papermc.io/repository/maven-public/com/velocitypowered/velocity-api/maven-metadata.xml" | sed -n 's:.*<release>\([^<]*\)</release>.*:\1:p' | head -n 1)

# PAPERAPI_VERSION will be selected
# API_VERSION will be determined based on version
ACF_VERSION="0.5.1"
JAVA_VERSION="21"
PLUGIN_VERSION="1.0.0"
MAVEN_COMPILE_VERSION="3.14.0"
MAVEN_SHADOW_VERSION="3.6.0"
MAVEN_RESOURCES_VERSION="3.3.1"

AUTHOR="spectrasonic"

COMPILER_SET=false

# === Directories ===

BASE_DIR="src/main"
RESOURCES_DIR="${BASE_DIR}/resources"
JAVA_DIR="${BASE_DIR}/java/com/${AUTHOR}/${PROJECT_NAME}"
TEMPLATES_DIR="/opt/mkplugin/templates"
SKILLS_DIR="/opt/mkplugin/skills"

# Resolve templates: installed location, else the copy shipped next to this script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ ! -d "$TEMPLATES_DIR" ] && [ -d "$SCRIPT_DIR/templates" ]; then
    TEMPLATES_DIR="$SCRIPT_DIR/templates"
fi
if [ ! -d "$TEMPLATES_DIR/maven" ] || [ ! -d "$TEMPLATES_DIR/gradle" ]; then
    echo "${RED}Templates not found at $TEMPLATES_DIR.${RESET} Run 'make install' or run this script from the repository."
    exit 1
fi

# Parse arguments
if [ $# -eq 0 ]; then
    # No args, prompt for both
    :
elif [ $# -eq 1 ]; then
    # Only project name, prompt for compiler
    PROJECT_NAME="$1"
elif [ $# -eq 2 ]; then
    # Project name and compiler
    PROJECT_NAME="$1"
    case $2 in
        gradle)
            COMPILER="gradle"
            COMPILER_SET=true
            ;;
        maven)
            COMPILER="maven"
            COMPILER_SET=true
            ;;
        velocity)
            COMPILER="velocity"
            COMPILER_SET=true
            ;;
        *)
            echo "${RED}Opción desconocida: $2. Usa 'gradle', 'maven' o 'velocity'."
            exit 1
            ;;
    esac
elif [ "$1" == "--help" ] || [ "$1" == "-h" ]; then
    echo "${RED}Uso:"
    echo "${GREEN}mkplugin ${BLUE}<project-name> ${YELLOW}[gradle|maven|velocity]"
    exit 1
else
    echo "${RED}Demasiados argumentos. Uso: mkplugin <project-name> [gradle|maven|velocity]"
    exit 1
fi

if [ "$COMPILER_SET" = false ]; then
    echo "${YELLOW}Select Compiler Project: ${RESET}"
    echo
    options=("maven (Paper)" "gradle (Paper)" "velocity (Gradle)")
    select_option "${options[@]}"
    choice=$?
    case "$choice" in
        0) COMPILER="maven" ;;
        1) COMPILER="gradle" ;;
        2) COMPILER="velocity" ;;
    esac
fi

if [ -z "$PROJECT_NAME" ]; then
    read -p "${BMAGENTA}${BLACK} Plugin Project:${RESET} " PROJECT_NAME
elif [ -d "$PROJECT_NAME" ]; then
    echo "${RED}El proyecto ya existe, ${WHITE}Usa otro nombre!"
    exit 1
fi

if [ "$COMPILER" = "velocity" ]; then
    JAVA_VERSION="25"
    if [ -z "$VELOCITY_API_VERSION" ]; then
        echo "${RED}No se pudo obtener la última versión de Velocity API desde PaperMC.${RESET}"
        exit 1
    fi
else
    # Select Minecraft Version
    echo "${YELLOW}Select Minecraft Version: ${RESET}"
    echo
    options=("1.20.1" "1.20.4" "1.21.1" "1.21.4" "1.21.8" "1.21.10" "1.21.11" "26.1.2" "26.2" "26.3")
    select_option "${options[@]}"
    choice=$?
    PAPERAPI_VERSION="${options[$choice]}"
fi

# Set API_VERSION based on PAPERAPI_VERSION
if [ "$COMPILER" != "velocity" ]; then
case "$PAPERAPI_VERSION" in
    1.20.*)
        API_VERSION="1.20"
        JAVA_VERSION="21"
        ;;
    1.21.*)
        API_VERSION="1.21"
        JAVA_VERSION="21"
        ;;
    26.*)
        API_VERSION="26"
        JAVA_VERSION="25"
        ;;
    *)
        API_VERSION="1.21"
        ;;
esac
fi

# Set complete PAPERAPI_VERSION for templates
if [ "$COMPILER" != "velocity" ]; then
case "$PAPERAPI_VERSION" in
    26.*)
        case "$COMPILER" in
            maven) PAPERAPI_VERSION="[${PAPERAPI_VERSION}.build,)" ;;
            gradle) PAPERAPI_VERSION="${PAPERAPI_VERSION}.build.+" ;;
        esac
        ;;
    1.20.*|1.21.*)
        PAPERAPI_VERSION="${PAPERAPI_VERSION}-R0.1-SNAPSHOT"
        ;;
esac
fi

# Gradle Projects Config
if [ "$COMPILER" != "maven" ]; then
    if ! command -v gradle >/dev/null 2>&1; then
        echo "${RED}Gradle not found in PATH.${RESET} Install Gradle to build the generated project."
        exit 1
    fi
fi

# Maven Project Config
if [ "$COMPILER" == "maven" ]; then
    echo "${RED}Maven Selected${RESET}"
    cp -a "$TEMPLATES_DIR/maven/." "$PWD/$PROJECT_NAME"
    cd "$PWD/$PROJECT_NAME"
    cp "$TEMPLATES_DIR/pom-template.xml" pom.xml
    sed -i '' "s|\${AUTHOR}|$AUTHOR|g" pom.xml
    sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" pom.xml
    sed -i '' "s|\${PLUGIN_VERSION}|$PLUGIN_VERSION|g" pom.xml
    sed -i '' "s|\${JAVA_VERSION}|$JAVA_VERSION|g" pom.xml
    sed -i '' "s|\${PAPERAPI_VERSION}|$PAPERAPI_VERSION|g" pom.xml
    sed -i '' "s|\${COMANDAPI_VERSION}|$COMANDAPI_VERSION|g" pom.xml
    sed -i '' "s|\${LOMBOK_VERSION}|$LOMBOK_VERSION|g" pom.xml
    sed -i '' "s|\${MINIMESSAGE_VERSION}|$MINIMESSAGE_VERSION|g" pom.xml
    sed -i '' "s|\${MAVEN_COMPILE_VERSION}|$MAVEN_COMPILE_VERSION|g" pom.xml
    sed -i '' "s|\${MAVEN_SHADOW_VERSION}|$MAVEN_SHADOW_VERSION|g" pom.xml
    sed -i '' "s|\${MAVEN_RESOURCES_VERSION}|$MAVEN_RESOURCES_VERSION|g" pom.xml


# Gradle Project Config
elif [ "$COMPILER" == "gradle" ]; then
    echo "${CYAN}Gradle Selected${RESET}"
    cp -a "$TEMPLATES_DIR/gradle/." "$PWD/$PROJECT_NAME"
    cd "$PWD/$PROJECT_NAME"

    # gradle.properties
    printf "org.gradle.caching=true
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
    # sed -i '' "s|\${AUTHOR}|$AUTHOR|g" build.gradle
    # sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" build.gradle
    # sed -i '' "s|\${PLUGIN_VERSION}|$PLUGIN_VERSION|g" build.gradle
    # sed -i '' "s|\${PAPERWEIGHT_VERSION}|$PAPERWEIGHT_VERSION|g" build.gradle
    # sed -i '' "s|\${GRADLE_SHADOW_VERSION}|$GRADLE_SHADOW_VERSION|g" build.gradle
    # sed -i '' "s|\${PAPERAPI_VERSION}|$PAPERAPI_VERSION|g" build.gradle
    # sed -i '' "s|\${COMANDAPI_VERSION}|$COMANDAPI_VERSION|g" build.gradle
    # sed -i '' "s|\${LOMBOK_VERSION}|$LOMBOK_VERSION|g" build.gradle
    # sed -i '' "s|\${MINIMESSAGE_VERSION}|$MINIMESSAGE_VERSION|g" build.gradle
    # sed -i '' "s|\${JAVA_VERSION}|$JAVA_VERSION|g" build.gradle

    # Settings.gradle
    cp "$TEMPLATES_DIR/settings-template.gradle" settings.gradle
    sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" settings.gradle

elif [ "$COMPILER" == "velocity" ]; then
    echo "${CYAN}Velocity (Gradle) Selected${RESET}"
    cp -a "$TEMPLATES_DIR/gradle/." "$PWD/$PROJECT_NAME"
    cd "$PWD/$PROJECT_NAME"
    rm -rf src
    mkdir -p "src/main/java/com/${AUTHOR}/${PROJECT_NAME}" src/main/resources
    printf "version=%s\ngroup=com.%s\nprojectName=%s\njavaVersion=%s\nvelocityApiVersion=%s\n" \
        "$PLUGIN_VERSION" "$AUTHOR" "$PROJECT_NAME" "$JAVA_VERSION" "$VELOCITY_API_VERSION" > gradle.properties
    cp "$TEMPLATES_DIR/velocity-build-template.gradle" build.gradle
    cp "$TEMPLATES_DIR/settings-template.gradle" settings.gradle
    sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" settings.gradle
    cp "$TEMPLATES_DIR/VelocityMain-template.java" "src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
    PLUGIN_ID=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_-]/-/g' | cut -c1-64)
    case "$PLUGIN_ID" in [a-z]*) ;; *) PLUGIN_ID="plugin-${PLUGIN_ID}" ;; esac
    sed -i '' "s|\${AUTHOR}|$AUTHOR|g" "src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
    sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" "src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
    sed -i '' "s|\${PLUGIN_ID}|$PLUGIN_ID|g" "src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
    sed -i '' "s|\${PLUGIN_VERSION}|$PLUGIN_VERSION|g" "src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
    cp "$TEMPLATES_DIR/Velocity-AGENTS-template.md" AGENTS.md
    sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" AGENTS.md
fi

# Download Paper Agent
if [ "$COMPILER" != "velocity" ]; then
    command curl https://gitlab.com/Spectrasonic/agents/-/raw/master/minecraft/papemc_plugin_agent-en.md -o ${PWD}/AGENTS.md
fi

# Copy Agent Skills (.agents / .claude) to project root
for skills_folder in .agents .claude; do
    [ "$COMPILER" = "velocity" ] && continue
    if [ -d "$SKILLS_DIR/${skills_folder}" ]; then
        cp -R "$SKILLS_DIR/${skills_folder}" "$PWD/"
        find "$PWD/${skills_folder}" -name '.DS_Store' -type f -delete
    fi
done

# Save Files
if [ "$COMPILER" != "velocity" ]; then
mkdir -p "$PWD/src/main/resources"
mkdir -p "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}"/{managers,commands,events,listeners,enums}

cp "$TEMPLATES_DIR/plugin-template.yml" "$PWD/src/main/resources/plugin.yml"
sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" "$PWD/src/main/resources/plugin.yml"
sed -i '' "s|\${AUTHOR}|$AUTHOR|g" "$PWD/src/main/resources/plugin.yml"
sed -i '' "s|\${API_VERSION}|$API_VERSION|g" "$PWD/src/main/resources/plugin.yml"

touch "$PWD/src/main/resources/config.yml"

cp "$TEMPLATES_DIR/Main-template.java" "${PWD}/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
sed -i '' "s|\${AUTHOR}|$AUTHOR|g" "${PWD}/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"
sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" "${PWD}/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/Main.java"

cp "$TEMPLATES_DIR/CommandManager-template.java" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/CommandManager.java"
sed -i '' "s|\${AUTHOR}|$AUTHOR|g" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/CommandManager.java"
sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/CommandManager.java"

cp "$TEMPLATES_DIR/EventManager-template.java" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/EventManager.java"
sed -i '' "s|\${AUTHOR}|$AUTHOR|g" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/EventManager.java"
sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/EventManager.java"

cp "$TEMPLATES_DIR/ConfigManager-template.java" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/ConfigManager.java"
sed -i '' "s|\${AUTHOR}|$AUTHOR|g" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/ConfigManager.java"
sed -i '' "s|\${PROJECT_NAME}|$PROJECT_NAME|g" "$PWD/src/main/java/com/${AUTHOR}/${PROJECT_NAME}/managers/ConfigManager.java"

fi

if [ -d .git ]; then
    command rm -rf .git/
fi

command git init -q

# Git Commands
command git add .
command git commit -m "🌱 - Initial commit"
command git checkout -b dev

echo " "
# Print Project Info
echo "Project: ${MAGENTA}${PROJECT_NAME}${RESET} created successfully.${RESET}"
if [ "$COMPILER" = "velocity" ]; then
    echo "Compiler: ${CYAN}gradle${RESET}"
    echo "Platform: ${MAGENTA}Velocity API ${VELOCITY_API_VERSION}"
else
    echo "Compiler: ${CYAN}${COMPILER}${RESET}"
    echo "Paper: ${MAGENTA}${PAPERAPI_VERSION}"
fi

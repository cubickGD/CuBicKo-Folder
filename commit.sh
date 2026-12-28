#!/bin/sh

set -e

CURFILE="version.txt"

# Colores
GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RESET='\033[0m'

pause() {
    printf "\nPresiona ENTER para continuar..."
    read -r _
}

header() {
    clear 2>/dev/null || true
    echo "================================"
    echo "       GIT MINI MANAGER"
    echo "================================"
    echo ""
    echo " Repositorio: $(basename "$(pwd)")"
    echo " Rama: $(git branch --show-current 2>/dev/null || echo desconocida)"
    echo ""
}

has_changes() {
    [ -n "$(git status --porcelain)" ]
}

# =================================
# PUSH
# =================================


do_push() {
    echo ""
    echo "Preparando PUSH..."

    if [ ! -f "$CURFILE" ]; then
        echo "Falta $CURFILE"
        return 1
    fi

    CUR="$(tr -d '\r\n' < "$CURFILE")"

    if [ -z "$CUR" ]; then
        echo "Version vacia."
        return 1
    fi

    if ! has_changes; then
        echo "No hay cambios para subir."
        return 0
    fi

    echo ""
    echo "Cambios detectados:"
    git status --short

    echo ""
    echo "================================"
    echo "       TIPO DE PUBLICACION"
    echo "================================"
    echo ""
    echo "[1] Sacar version"
    echo "[2] Solo lanzar source"
    echo "[3] Cancelar"
    echo ""

    printf "Selecciona: "
    read -r MODE

    case "$MODE" in
        1)
            NEXT="$(printf '%s' "$CUR" |
                awk -F. 'BEGIN{OFS="."} {$NF=$NF+1; print}')"

            echo ""
            echo "Nueva version: $CUR -> $NEXT"
            printf "¿Confirmar? [S/N]: "
            read -r RESP

            case "$RESP" in
                s|S|si|SI|sí|Sí)
                    printf '%s\n' "$NEXT" > "$CURFILE"

                    git add .

                    git commit -m "Release $NEXT"

                    git tag "$NEXT"

                    git push -u origin HEAD
                    git push origin "$NEXT"

                    echo ""
                    echo "¡VERSION PUBLICADA!"
                    echo "$CUR -> $NEXT"
                    ;;
                *)
                    echo "Operacion cancelada."
                    ;;
            esac
            ;;

        2)
            echo ""
            printf "¿Subir solamente el source? [S/N]: "
            read -r RESP

            case "$RESP" in
                s|S|si|SI|sí|Sí)
                    git add .
                    git commit -m "Source update $CUR"
                    git push -u origin HEAD

                    echo ""
                    echo "¡SOURCE PUBLICADO!"
                    echo "Version conservada: $CUR"
                    ;;
                *)
                    echo "Operacion cancelada."
                    ;;
            esac
            ;;

        *)
            echo "Operacion cancelada."
            ;;
    esac
}


# =================================
# PULL
# =================================

do_pull() {
    echo ""
    echo "Preparando PULL..."

    if has_changes; then
        echo "${RED}Hay cambios locales sin guardar.${RESET}"
        echo ""
        git status --short
        echo ""
        echo "Primero debes hacer PUSH o guardar tus cambios."
        echo "No se modifico ningun archivo."
        return
    fi

    BRANCH="$(git branch --show-current)"

    if [ -z "$BRANCH" ]; then
        echo "${RED}No estas en una rama normal.${RESET}"
        return
    fi

    echo ""
    echo "Rama: $BRANCH"
    echo "Se descargaran los cambios del repositorio."
    echo "" 
    printf "¿Continuar? [S/N]: "
    read -r RESP

    case "$RESP" in
        s|S|si|SI|sí|Sí)
            echo ""
            echo "Descargando cambios..."

            if git rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
                git pull --rebase
            else
                git pull --rebase origin "$BRANCH"
            fi

            echo ""
            echo "${GREEN}¡PULL COMPLETADO!${RESET}"
            ;;
        *)
            echo "Operacion cancelada."
            ;;
    esac
}

# =================================
# MENU
# =================================

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Este directorio no es un repositorio Git."
    exit 1
fi

if ! git remote get-url origin >/dev/null 2>&1; then
    echo "No existe un remoto llamado origin."
    exit 1
fi

while true; do
    header

    echo "  [1] PUSH          Subir cambios"
    echo "  [2] PULL          Descargar cambios"
    echo "  [3] SINCRONIZAR   Pull + Push"
    echo "  [4] STATUS        Ver estado"
    echo "  [5] SALIR"
    echo ""
    printf "Selecciona una opcion: "

    read -r OPTION

    case "$OPTION" in
        1)
            do_push || echo "${RED}El PUSH no pudo completarse.${RESET}"
            pause
            ;;
        2)
            do_pull || echo "${RED}El PULL no pudo completarse.${RESET}"
            pause
            ;;
        3)
            do_pull || {
                echo "No se pudo completar el PULL."
                pause
                continue
            }

            if ! has_changes; then
                do_push || echo "${RED}El PUSH no pudo completarse.${RESET}"
            else
                echo "Hay cambios locales. No se ejecutara PUSH."
            fi
            pause
            ;;
        4)
            echo ""
            git status
            pause
            ;;
        5)
            echo "¡Hasta luego!"
            exit 0
            ;;
        *)
            echo "${RED}Opcion no valida.${RESET}"
            pause
            ;;
    esac
done


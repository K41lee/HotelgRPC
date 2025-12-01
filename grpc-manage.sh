#!/bin/bash

# 🚀 Scripts de gestion du projet gRPC Hotel

set -e

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction d'affichage avec couleur
print_info() {
    echo -e "${BLUE}ℹ ${1}${NC}"
}

print_success() {
    echo -e "${GREEN}✓ ${1}${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ ${1}${NC}"
}

print_error() {
    echo -e "${RED}✗ ${1}${NC}"
}

print_header() {
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  ${1}${BLUE}${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# ==================== Commandes de Build ====================

build_grpc_commons() {
    print_header "Compilation du module grpc-commons"
    cd grpc-commons
    mvn clean compile
    print_success "Module grpc-commons compilé"
    cd ..
}

install_grpc_commons() {
    print_header "Installation du module grpc-commons"
    cd grpc-commons
    mvn clean install
    print_success "Module grpc-commons installé dans le repo Maven local"
    cd ..
}

build_all() {
    print_header "Compilation de tous les modules"
    mvn clean install -DskipTests
    print_success "Tous les modules compilés"
}

# ==================== Commandes de Génération ====================

generate_proto() {
    print_header "Génération du code depuis les fichiers .proto"
    cd grpc-commons
    mvn protobuf:compile protobuf:compile-custom
    print_success "Code généré dans target/generated-sources/"

    print_info "Fichiers générés:"
    find target/generated-sources -name "*.java" | wc -l
    cd ..
}

show_generated_files() {
    print_header "Liste des fichiers générés"
    cd grpc-commons

    echo "Services gRPC:"
    find target/generated-sources -name "*Grpc.java" | sed 's/.*\//  - /'

    echo ""
    echo "Messages Protobuf (exemples):"
    find target/generated-sources -name "*.java" | grep -v "OrBuilder" | grep -v "Grpc" | head -10 | sed 's/.*\//  - /'

    cd ..
}

# ==================== Commandes de Validation ====================

validate_proto() {
    print_header "Validation des fichiers .proto"

    for proto_file in grpc-commons/src/main/proto/*.proto; do
        if [ -f "$proto_file" ]; then
            print_info "Validation de: $(basename $proto_file)"
            # Simple validation syntaxique
            if protoc --proto_path=grpc-commons/src/main/proto --java_out=/tmp "$proto_file" 2>/dev/null; then
                print_success "$(basename $proto_file) est valide"
            else
                print_warning "$(basename $proto_file) - vérifier la syntaxe"
            fi
        fi
    done
}

check_dependencies() {
    print_header "Vérification des dépendances"

    # Vérifier Maven
    if command -v mvn &> /dev/null; then
        MAVEN_VERSION=$(mvn --version | head -n 1)
        print_success "Maven installé: $MAVEN_VERSION"
    else
        print_error "Maven non installé"
    fi

    # Vérifier Java
    if command -v java &> /dev/null; then
        JAVA_VERSION=$(java -version 2>&1 | head -n 1)
        print_success "Java installé: $JAVA_VERSION"
    else
        print_error "Java non installé"
    fi

    # Vérifier protoc
    if command -v protoc &> /dev/null; then
        PROTOC_VERSION=$(protoc --version)
        print_success "Protoc installé: $PROTOC_VERSION"
    else
        print_warning "Protoc non installé (utilisera la version Maven)"
    fi
}

# ==================== Commandes de Test ====================

run_example() {
    print_header "Exécution de l'exemple gRPC"
    cd grpc-commons
    mvn exec:java -Dexec.mainClass="org.examples.hotel.grpc.examples.GrpcExamples"
    cd ..
}

test_grpc_service() {
    print_header "Test du service gRPC (nécessite grpcurl)"

    if ! command -v grpcurl &> /dev/null; then
        print_warning "grpcurl non installé"
        print_info "Installation: go install github.com/fullstorydev/grpcurl/cmd/grpcurl@latest"
        return
    fi

    local host=${1:-localhost}
    local port=${2:-9090}

    print_info "Test de connexion à $host:$port"

    # Lister les services
    print_info "Services disponibles:"
    grpcurl -plaintext $host:$port list || print_error "Impossible de se connecter"

    # Test ping si le service est disponible
    print_info "Test Ping:"
    grpcurl -plaintext -d '{"message":"test"}' \
        $host:$port org.examples.hotel.grpc.HotelService/Ping || \
        print_warning "Service non disponible"
}

# ==================== Commandes de Nettoyage ====================

clean_all() {
    print_header "Nettoyage de tous les modules"
    mvn clean
    print_success "Tous les modules nettoyés"
}

clean_generated() {
    print_header "Suppression du code généré"
    rm -rf grpc-commons/target/generated-sources
    print_success "Code généré supprimé"
}

# ==================== Commandes d'Information ====================

show_structure() {
    print_header "Structure du module grpc-commons"
    tree -L 4 grpc-commons/ -I 'target' || ls -R grpc-commons/
}

show_proto_stats() {
    print_header "Statistiques des fichiers .proto"

    echo "Nombre de fichiers .proto:"
    find grpc-commons/src/main/proto -name "*.proto" | wc -l

    echo ""
    echo "Détails par fichier:"
    for proto_file in grpc-commons/src/main/proto/*.proto; do
        if [ -f "$proto_file" ]; then
            filename=$(basename "$proto_file")
            lines=$(wc -l < "$proto_file")
            messages=$(grep -c "^message " "$proto_file" || echo 0)
            services=$(grep -c "^service " "$proto_file" || echo 0)
            rpcs=$(grep -c "  rpc " "$proto_file" || echo 0)

            echo "  $filename:"
            echo "    - Lignes: $lines"
            echo "    - Messages: $messages"
            echo "    - Services: $services"
            echo "    - RPCs: $rpcs"
        fi
    done
}

show_migration_status() {
    print_header "État de la migration gRPC"

    if [ -f "MIGRATION_STATUS.md" ]; then
        print_success "Fichier MIGRATION_STATUS.md trouvé"
        echo ""
        head -50 MIGRATION_STATUS.md
    else
        print_warning "Fichier MIGRATION_STATUS.md non trouvé"
    fi
}

# ==================== Menu Principal ====================

show_menu() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║          🚀 Gestion du Projet gRPC Hotel                  ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
    echo "BUILD:"
    echo "  1)  Compiler grpc-commons"
    echo "  2)  Installer grpc-commons (dans repo Maven local)"
    echo "  3)  Compiler tous les modules"
    echo "  4)  Générer le code depuis .proto"
    echo ""
    echo "VALIDATION:"
    echo "  5)  Vérifier les dépendances"
    echo "  6)  Valider les fichiers .proto"
    echo "  7)  Afficher les fichiers générés"
    echo ""
    echo "TEST:"
    echo "  8)  Exécuter l'exemple gRPC"
    echo "  9)  Tester un service gRPC (grpcurl)"
    echo ""
    echo "INFORMATION:"
    echo "  10) Afficher la structure du projet"
    echo "  11) Statistiques des fichiers .proto"
    echo "  12) État de la migration"
    echo ""
    echo "NETTOYAGE:"
    echo "  13) Nettoyer tous les modules"
    echo "  14) Supprimer le code généré"
    echo ""
    echo "  0)  Quitter"
    echo ""
}

# ==================== Exécution ====================

# Si un argument est passé, exécuter la commande directement
if [ $# -gt 0 ]; then
    case "$1" in
        build) build_grpc_commons ;;
        install) install_grpc_commons ;;
        build-all) build_all ;;
        generate) generate_proto ;;
        validate) validate_proto ;;
        check) check_dependencies ;;
        example) run_example ;;
        test) test_grpc_service "$2" "$3" ;;
        clean) clean_all ;;
        clean-gen) clean_generated ;;
        structure) show_structure ;;
        stats) show_proto_stats ;;
        status) show_migration_status ;;
        files) show_generated_files ;;
        *)
            echo "Commande inconnue: $1"
            echo ""
            echo "Commandes disponibles:"
            echo "  ./grpc-manage.sh build          - Compiler grpc-commons"
            echo "  ./grpc-manage.sh install        - Installer grpc-commons"
            echo "  ./grpc-manage.sh build-all      - Compiler tous les modules"
            echo "  ./grpc-manage.sh generate       - Générer code depuis .proto"
            echo "  ./grpc-manage.sh validate       - Valider les .proto"
            echo "  ./grpc-manage.sh check          - Vérifier dépendances"
            echo "  ./grpc-manage.sh example        - Exécuter l'exemple"
            echo "  ./grpc-manage.sh test [host] [port] - Tester service gRPC"
            echo "  ./grpc-manage.sh clean          - Nettoyer"
            echo "  ./grpc-manage.sh stats          - Statistiques .proto"
            echo "  ./grpc-manage.sh status         - État migration"
            exit 1
            ;;
    esac
else
    # Mode interactif
    while true; do
        show_menu
        read -p "Choisir une option: " choice

        case $choice in
            1) build_grpc_commons ;;
            2) install_grpc_commons ;;
            3) build_all ;;
            4) generate_proto ;;
            5) check_dependencies ;;
            6) validate_proto ;;
            7) show_generated_files ;;
            8) run_example ;;
            9)
                read -p "Host (localhost): " host
                read -p "Port (9090): " port
                test_grpc_service "${host:-localhost}" "${port:-9090}"
                ;;
            10) show_structure ;;
            11) show_proto_stats ;;
            12) show_migration_status ;;
            13) clean_all ;;
            14) clean_generated ;;
            0)
                print_info "Au revoir!"
                exit 0
                ;;
            *) print_error "Option invalide" ;;
        esac

        echo ""
        read -p "Appuyez sur Entrée pour continuer..."
    done
fi


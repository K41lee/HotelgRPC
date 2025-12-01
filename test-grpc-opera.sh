#!/bin/bash

# Script de test gRPC pour server-opera
# Usage: ./test-grpc-opera.sh

set -e

# Couleurs
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

HOST="localhost"
PORT="9090"
SERVICE="org.examples.hotel.grpc.HotelService"

echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║${NC}  Tests gRPC - server-opera (port $PORT)                    ${BLUE}║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Vérifier si grpcurl est installé
if ! command -v grpcurl &> /dev/null; then
    echo -e "${RED}✗ grpcurl n'est pas installé${NC}"
    echo -e "${YELLOW}Installation:${NC}"
    echo "  go install github.com/fullstorydev/grpcurl/cmd/grpcurl@latest"
    echo "  ou télécharger depuis: https://github.com/fullstorydev/grpcurl/releases"
    exit 1
fi

echo -e "${GREEN}✓ grpcurl est installé${NC}"
echo ""

# Fonction pour exécuter un test
run_test() {
    local test_name=$1
    local rpc_method=$2
    local data=$3

    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}Test:${NC} $test_name"
    echo -e "${YELLOW}RPC:${NC} $rpc_method"
    echo ""

    if grpcurl -plaintext $HOST:$PORT $SERVICE/$rpc_method -d "$data" 2>&1; then
        echo ""
        echo -e "${GREEN}✓ Test réussi${NC}"
    else
        echo ""
        echo -e "${RED}✗ Test échoué${NC}"
    fi

    echo ""
}

# Test 1: Ping
run_test "Ping (Health Check)" "Ping" '{"message":"test-grpc-opera"}'

# Test 2: GetCatalog
run_test "GetCatalog" "GetCatalog" '{"hotel_id":"opera","include_images":true}'

# Test 3: SearchOffers (recherche simple)
run_test "SearchOffers (simple)" "SearchOffers" '{
  "city":"Montpellier",
  "num_persons":2
}'

# Test 4: SearchOffers (avec dates)
run_test "SearchOffers (avec dates)" "SearchOffers" '{
  "city":"Montpellier",
  "arrival_date":{"year":2025,"month":12,"day":15},
  "departure_date":{"year":2025,"month":12,"day":18},
  "num_persons":2
}'

# Test 5: SearchOffers (avec fourchette prix)
run_test "SearchOffers (avec prix)" "SearchOffers" '{
  "city":"Montpellier",
  "arrival_date":{"year":2025,"month":12,"day":15},
  "departure_date":{"year":2025,"month":12,"day":18},
  "num_persons":2,
  "price_range":{"min_price":100,"max_price":300}
}'

# Test 6: MakeReservation
run_test "MakeReservation" "MakeReservation" '{
  "hotel_id":"opera",
  "room_id":"201",
  "client_name":"Jean Dupont",
  "client_email":"jean.dupont@example.com",
  "client_phone":"+33612345678",
  "arrival_date":{"year":2025,"month":12,"day":15},
  "departure_date":{"year":2025,"month":12,"day":18},
  "num_persons":2
}'

# Test 7: GetReservation (non implémenté)
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}Test:${NC} GetReservation (doit retourner UNIMPLEMENTED)"
echo -e "${YELLOW}RPC:${NC} GetReservation"
echo ""

if grpcurl -plaintext $HOST:$PORT $SERVICE/GetReservation -d '{"reservation_id":"test-123"}' 2>&1 | grep -q "UNIMPLEMENTED"; then
    echo -e "${GREEN}✓ Retourne bien UNIMPLEMENTED comme prévu${NC}"
else
    echo -e "${YELLOW}⚠ Comportement différent de prévu${NC}"
fi

echo ""

# Test 8: CancelReservation (non implémenté)
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}Test:${NC} CancelReservation (doit retourner success=false)"
echo -e "${YELLOW}RPC:${NC} CancelReservation"
echo ""

if grpcurl -plaintext $HOST:$PORT $SERVICE/CancelReservation -d '{"reservation_id":"test-123","reason":"Test"}' 2>&1; then
    echo ""
    echo -e "${GREEN}✓ Test réussi${NC}"
else
    echo ""
    echo -e "${RED}✗ Test échoué${NC}"
fi

echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║${NC}  Tests terminés                                            ${BLUE}║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${GREEN}Pour voir tous les services disponibles:${NC}"
echo "  grpcurl -plaintext $HOST:$PORT list"
echo ""
echo -e "${GREEN}Pour voir les détails d'un service:${NC}"
echo "  grpcurl -plaintext $HOST:$PORT describe $SERVICE"
echo ""


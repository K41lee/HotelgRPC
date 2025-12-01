#!/bin/bash

# Script de test pour agency-server avec gRPC
# Teste l'agrégation multi-hôtels via gRPC

set -e

# Couleurs
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║${NC}  Tests gRPC - agency-server (agrégation multi-hôtels)     ${BLUE}║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Vérifier que les serveurs sont démarrés
echo -e "${YELLOW}Vérification des serveurs gRPC...${NC}"
echo ""

# Test server-opera (9090)
if grpcurl -plaintext localhost:9090 list &> /dev/null; then
    echo -e "${GREEN}✓ server-opera est accessible (port 9090)${NC}"
else
    echo -e "${RED}✗ server-opera n'est pas accessible (port 9090)${NC}"
    echo -e "${YELLOW}  Démarrez-le avec: cd server-opera && java -jar target/hotel-server-soap-opera-1.0.1-SNAPSHOT.jar${NC}"
    exit 1
fi

# Test server-rivage (9091)
if grpcurl -plaintext localhost:9091 list &> /dev/null; then
    echo -e "${GREEN}✓ server-rivage est accessible (port 9091)${NC}"
else
    echo -e "${RED}✗ server-rivage n'est pas accessible (port 9091)${NC}"
    echo -e "${YELLOW}  Démarrez-le avec: cd server-rivage && java -jar target/hotel-server-soap-rivage-1.0.1-SNAPSHOT.jar${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✓ Tous les serveurs gRPC sont opérationnels${NC}"
echo ""

# Vérifier que agency-server est démarré (port TCP 7070)
echo -e "${YELLOW}Vérification de agency-server (port TCP 7070)...${NC}"
if nc -z localhost 7070 2>/dev/null; then
    echo -e "${GREEN}✓ agency-server est accessible${NC}"
else
    echo -e "${RED}✗ agency-server n'est pas accessible${NC}"
    echo -e "${YELLOW}  Démarrez-le avec: cd agency-server && java -jar target/agency-server-1.0.0.jar${NC}"
    echo -e "${YELLOW}  Assurez-vous que agency.use.grpc=true dans application.properties${NC}"
    exit 1
fi

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Test 1: Ping des serveurs via gRPC${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

grpcurl -plaintext localhost:9090 \
  org.examples.hotel.grpc.HotelService/Ping \
  -d '{"message":"test-from-agency"}' && echo -e "${GREEN}✓ Opera répond${NC}"

echo ""

grpcurl -plaintext localhost:9091 \
  org.examples.hotel.grpc.HotelService/Ping \
  -d '{"message":"test-from-agency"}' && echo -e "${GREEN}✓ Rivage répond${NC}"

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Test 2: Récupération des catalogues via gRPC${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo -e "${YELLOW}Catalogue Opera:${NC}"
grpcurl -plaintext localhost:9090 \
  org.examples.hotel.grpc.HotelService/GetCatalog \
  -d '{"hotel_id":"opera"}'

echo ""
echo -e "${YELLOW}Catalogue Rivage:${NC}"
grpcurl -plaintext localhost:9091 \
  org.examples.hotel.grpc.HotelService/GetCatalog \
  -d '{"hotel_id":"rivage"}'

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Test 3: Recherche d'offres multi-hôtels via gRPC${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo -e "${YELLOW}Recherche sur Opera:${NC}"
grpcurl -plaintext localhost:9090 \
  org.examples.hotel.grpc.HotelService/SearchOffers \
  -d '{
    "city":"Montpellier",
    "arrival_date":{"year":2025,"month":12,"day":15},
    "departure_date":{"year":2025,"month":12,"day":18},
    "num_persons":2
  }'

echo ""
echo -e "${YELLOW}Recherche sur Rivage:${NC}"
grpcurl -plaintext localhost:9091 \
  org.examples.hotel.grpc.HotelService/SearchOffers \
  -d '{
    "city":"Montpellier",
    "arrival_date":{"year":2025,"month":12,"day":15},
    "departure_date":{"year":2025,"month":12,"day":18},
    "num_persons":2
  }'

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Test 4: Test via agency-server (agrégation)${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo -e "${YELLOW}Envoi de requête TCP à agency-server...${NC}"
echo '{"op":"catalog.get"}' | nc localhost 7070

echo ""
echo '{"op":"offers.search","payload":{"ville":"Montpellier","arrivee":"2025-12-15","depart":"2025-12-18","nbPersonnes":2}}' | nc localhost 7070

echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║${NC}  Tests terminés                                            ${BLUE}║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

echo -e "${GREEN}✨ L'agence utilise maintenant gRPC pour interroger les hôtels !${NC}"
echo ""
echo -e "${YELLOW}Vérifiez les logs:${NC}"
echo "  - logs/agency.log     : Logs de l'agence (avec [gRPC-CLIENT])"
echo "  - logs/opera.log      : Logs de server-opera"
echo "  - logs/rivage.log     : Logs de server-rivage"
echo ""
echo -e "${YELLOW}Pour mesurer les performances:${NC}"
echo "  grep 'Found.*offers.*gRPC' logs/agency.log"
echo "  grep 'duration.*ms' logs/agency.log"
echo ""


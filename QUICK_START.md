# 🚀 Guide de Démarrage Rapide - gRPC Migration

## 📋 Ce qui a été fait (Phase 1)

✅ **Module grpc-commons créé et installé**
- 3 fichiers Protocol Buffers (common.proto, hotel.proto, agency.proto)
- 82 fichiers Java générés automatiquement
- 3 utilitaires (DateConverter, ErrorHandler, LoggingInterceptor)
- Documentation complète
- Script de gestion

---

## 🎯 Commandes Essentielles

### Compilation et Build

```bash
# Compiler le module grpc-commons
cd grpc-commons && mvn clean compile

# Installer grpc-commons dans le repo Maven local
cd grpc-commons && mvn clean install

# Compiler tout le projet
mvn clean install
```

### Utilisation du Script de Gestion

```bash
# Mode interactif (menu)
./grpc-manage.sh

# Commandes directes
./grpc-manage.sh build          # Compiler grpc-commons
./grpc-manage.sh install        # Installer dans repo Maven
./grpc-manage.sh stats          # Statistiques .proto
./grpc-manage.sh check          # Vérifier dépendances
./grpc-manage.sh files          # Voir fichiers générés
./grpc-manage.sh status         # État migration
```

### Voir les Fichiers Générés

```bash
# Lister tous les fichiers Java générés
find grpc-commons/target/generated-sources -name "*.java"

# Voir les services gRPC
find grpc-commons/target/generated-sources -name "*Grpc.java"

# Statistiques
./grpc-manage.sh stats
```

---

## 📚 Documentation Disponible

| Fichier | Description |
|---------|-------------|
| `PLAN_MIGRATION_GRPC.md` | Plan détaillé en 10 étapes |
| `MIGRATION_STATUS.md` | État d'avancement et checklist |
| `SYNTHESE_GRPC_COMMONS.md` | Synthèse complète du module |
| `grpc-commons/README.md` | Documentation du module |
| `grpc-manage.sh` | Script de gestion (exécutable) |

**Lire la documentation :**
```bash
cat PLAN_MIGRATION_GRPC.md
cat MIGRATION_STATUS.md
cat SYNTHESE_GRPC_COMMONS.md
cat grpc-commons/README.md
```

---

## 🔧 Prochaine Étape : Phase 2

### Objectif
Implémenter le service gRPC dans `server-opera`

### 1. Ajouter la dépendance grpc-commons

Éditer `server-opera/pom.xml` et ajouter :

```xml
<dependency>
    <groupId>org.examples</groupId>
    <artifactId>grpc-commons</artifactId>
    <version>1.0.0</version>
</dependency>
```

### 2. Créer la structure

```bash
mkdir -p server-opera/src/main/java/org/examples/server/grpc
```

### 3. Créer les fichiers

Fichiers à créer dans `server-opera/src/main/java/org/examples/server/grpc/` :

- **HotelGrpcServiceImpl.java** : Implémentation du service
- **ProtoMapper.java** : Conversion DTO ↔ Proto
- **GrpcServerStarter.java** : Démarrage du serveur gRPC

### 4. Configuration

Éditer `server-opera/src/main/resources/application.properties` :

```properties
# Port gRPC
grpc.server.port=9090

# Garder le port REST/SOAP pour cohabitation
server.port=8080
```

### 5. Compiler et tester

```bash
cd server-opera
mvn clean package
java -jar target/hotel-server-soap-opera-1.0.1-SNAPSHOT.jar
```

### 6. Tester le service gRPC

**Avec grpcurl** (si installé) :
```bash
# Lister les services
grpcurl -plaintext localhost:9090 list

# Ping
grpcurl -plaintext -d '{"message":"test"}' \
  localhost:9090 org.examples.hotel.grpc.HotelService/Ping

# GetCatalog
grpcurl -plaintext -d '{"hotel_id":"opera","include_images":true}' \
  localhost:9090 org.examples.hotel.grpc.HotelService/GetCatalog
```

**Installer grpcurl** :
```bash
# Avec Go
go install github.com/fullstorydev/grpcurl/cmd/grpcurl@latest

# Ou télécharger depuis
# https://github.com/fullstorydev/grpcurl/releases
```

---

## 📖 Exemples de Code

### Exemple : Implémentation d'un RPC

```java
import org.examples.hotel.grpc.*;
import io.grpc.stub.StreamObserver;

public class HotelGrpcServiceImpl extends HotelServiceGrpc.HotelServiceImplBase {
    
    @Autowired
    private HotelDatabaseService databaseService;
    
    @Override
    public void getCatalog(CatalogRequest request, 
                          StreamObserver<HotelCatalog> responseObserver) {
        try {
            // Récupérer les données depuis la DB
            CatalogDTO catalogDto = databaseService.getCatalog();
            
            // Convertir en Proto
            HotelCatalog catalog = ProtoMapper.toProtoCatalog(catalogDto);
            
            // Envoyer la réponse
            responseObserver.onNext(catalog);
            responseObserver.onCompleted();
            
        } catch (Exception e) {
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }
}
```

### Exemple : Démarrage du serveur

```java
import io.grpc.Server;
import io.grpc.ServerBuilder;

public class GrpcServerStarter {
    
    public static void startGrpcServer(int port, HotelGrpcServiceImpl service) 
            throws IOException {
        Server server = ServerBuilder.forPort(port)
            .addService(service)
            .intercept(new LoggingInterceptor())
            .build()
            .start();
        
        System.out.println("✓ Serveur gRPC démarré sur le port " + port);
        
        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            System.err.println("Arrêt du serveur gRPC...");
            server.shutdown();
        }));
        
        return server;
    }
}
```

### Exemple : Mapper DTO → Proto

```java
import org.examples.hotel.grpc.*;
import org.examples.hotel.grpc.util.DateConverter;
import dto.*;

public class ProtoMapper {
    
    public static HotelCatalog toProtoCatalog(CatalogDTO dto) {
        HotelCatalog.Builder builder = HotelCatalog.newBuilder()
            .setHotel(toProtoHotelInfo(dto.getHotel()))
            .setTotalRooms(dto.getTotalRooms());
        
        for (RoomTypeDTO room : dto.getRoomTypes()) {
            builder.addRoomTypes(toProtoRoomType(room));
        }
        
        return builder.build();
    }
    
    public static HotelInfo toProtoHotelInfo(HotelInfoDTO dto) {
        return HotelInfo.newBuilder()
            .setId(dto.getId())
            .setName(dto.getName())
            .setStars(dto.getStars())
            .setDescription(dto.getDescription())
            .build();
    }
    
    public static RoomType toProtoRoomType(RoomTypeDTO dto) {
        return RoomType.newBuilder()
            .setId(dto.getId())
            .setCategory(dto.getCategory())
            .setCapacity(dto.getCapacity())
            .setPricePerNight(dto.getPricePerNight())
            .setAvailableCount(dto.getAvailableCount())
            .build();
    }
}
```

---

## 🐛 Dépannage

### Erreur : "Cannot resolve symbol HotelServiceGrpc"

**Solution :**
```bash
# Recompiler grpc-commons
cd grpc-commons && mvn clean install

# Recompiler server-opera
cd server-opera && mvn clean compile
```

### Erreur : Port déjà utilisé

**Solution :**
```bash
# Voir quel processus utilise le port
lsof -i :9090

# Tuer le processus
kill -9 <PID>
```

### Erreur : "package org.examples.hotel.grpc does not exist"

**Solution :**
Vérifier que la dépendance est bien ajoutée dans `pom.xml` :
```xml
<dependency>
    <groupId>org.examples</groupId>
    <artifactId>grpc-commons</artifactId>
    <version>1.0.0</version>
</dependency>
```

---

## 📊 Progression de la Migration

```
Phase 1: Préparation                    ✅ TERMINÉE
├─ Module grpc-commons                  ✅
├─ Fichiers .proto                      ✅
├─ Code généré                          ✅
└─ Documentation                        ✅

Phase 2: Serveurs Hôtels                🔄 EN COURS
├─ server-opera                         ⏳ À faire
└─ server-rivage                        ⏳ À faire

Phase 3: Clients                        ⏳ À venir
├─ agency-server                        ⏳
└─ client-cli                           ⏳

Phase 4: Services Agence                ⏳ À venir
└─ AgencyGrpcService                    ⏳

Phase 5: Finalisation                   ⏳ À venir
├─ Nettoyage code legacy                ⏳
└─ Optimisation production              ⏳
```

---

## 🎯 Checklist Phase 2

- [ ] Ajouter dépendance grpc-commons dans server-opera/pom.xml
- [ ] Créer HotelGrpcServiceImpl.java
- [ ] Créer ProtoMapper.java
- [ ] Créer GrpcServerStarter.java
- [ ] Configurer application.properties
- [ ] Compiler le projet
- [ ] Démarrer le serveur
- [ ] Tester avec grpcurl
- [ ] Répéter pour server-rivage

---

## 🆘 Aide

**Questions fréquentes :**
- Comment utiliser DateConverter ? → Voir `grpc-commons/README.md`
- Comment gérer les erreurs ? → Utiliser `ErrorHandler.toGrpcException(e)`
- Comment logger ? → Ajouter `LoggingInterceptor` au serveur

**Ressources :**
- Documentation gRPC : https://grpc.io/docs/languages/java/
- Protocol Buffers : https://developers.google.com/protocol-buffers
- Exemples officiels : https://github.com/grpc/grpc-java/tree/master/examples

---

**Dernière mise à jour :** 2025-12-01  
**Version :** grpc-commons 1.0.0  
**Statut :** ✅ Phase 1 complète, prêt pour Phase 2


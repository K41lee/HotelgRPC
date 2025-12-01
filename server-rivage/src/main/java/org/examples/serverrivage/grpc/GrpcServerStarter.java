package org.examples.serverrivage.grpc;

import io.grpc.Server;
import io.grpc.ServerBuilder;
import org.examples.hotel.grpc.util.LoggingInterceptor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import javax.annotation.PreDestroy;
import java.io.IOException;
import java.util.concurrent.TimeUnit;

/**
 * Gestionnaire du serveur gRPC pour server-opera
 * Démarre automatiquement le serveur gRPC au démarrage de l'application Spring Boot
 */
@Component
public class GrpcServerStarter {

    private static final Logger logger = LoggerFactory.getLogger(GrpcServerStarter.class);

    @Value("${grpc.server.port:9090}")
    private int grpcPort;

    @Value("${grpc.enabled:true}")
    private boolean grpcEnabled;

    @Autowired
    private HotelGrpcServiceImpl hotelGrpcService;

    private Server grpcServer;

    /**
     * Démarre le serveur gRPC une fois que Spring Boot est prêt
     */
    @EventListener(ApplicationReadyEvent.class)
    public void startGrpcServer() {
        if (!grpcEnabled) {
            logger.info("[gRPC] gRPC server is disabled");
            return;
        }

        try {
            grpcServer = ServerBuilder.forPort(grpcPort)
                    .addService(hotelGrpcService)
                    .intercept(new LoggingInterceptor())
                    .build()
                    .start();

            logger.info("╔════════════════════════════════════════════════════════════╗");
            logger.info("║  ✓ Serveur gRPC démarré avec succès                       ║");
            logger.info("║  Port: {}                                               ║", grpcPort);
            logger.info("║  Service: HotelService (Opera)                            ║");
            logger.info("╚════════════════════════════════════════════════════════════╝");

            // Hook pour arrêt propre
            Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                logger.info("[gRPC] Arrêt du serveur gRPC (shutdown hook)...");
                try {
                    stopGrpcServer();
                } catch (InterruptedException e) {
                    logger.error("[gRPC] Erreur lors de l'arrêt du serveur", e);
                }
                logger.info("[gRPC] ✓ Serveur gRPC arrêté");
            }));

        } catch (IOException e) {
            logger.error("[gRPC] Erreur lors du démarrage du serveur gRPC sur le port {}", grpcPort, e);
            throw new RuntimeException("Failed to start gRPC server", e);
        }
    }

    /**
     * Arrête le serveur gRPC proprement
     */
    @PreDestroy
    public void stopGrpcServer() throws InterruptedException {
        if (grpcServer != null && !grpcServer.isShutdown()) {
            logger.info("[gRPC] Arrêt du serveur gRPC...");
            grpcServer.shutdown();

            // Attendre jusqu'à 30 secondes pour l'arrêt propre
            if (!grpcServer.awaitTermination(30, TimeUnit.SECONDS)) {
                logger.warn("[gRPC] Le serveur n'a pas terminé à temps, arrêt forcé");
                grpcServer.shutdownNow();

                // Attendre encore un peu
                if (!grpcServer.awaitTermination(5, TimeUnit.SECONDS)) {
                    logger.error("[gRPC] Le serveur n'a pas pu être arrêté proprement");
                }
            }

            logger.info("[gRPC] ✓ Serveur gRPC arrêté avec succès");
        }
    }

    /**
     * Bloque jusqu'à l'arrêt du serveur (utile pour les tests)
     */
    public void blockUntilShutdown() throws InterruptedException {
        if (grpcServer != null) {
            grpcServer.awaitTermination();
        }
    }

    /**
     * Retourne true si le serveur gRPC est en cours d'exécution
     */
    public boolean isRunning() {
        return grpcServer != null && !grpcServer.isShutdown();
    }

    /**
     * Retourne le port sur lequel le serveur gRPC écoute
     */
    public int getPort() {
        return grpcPort;
    }
}


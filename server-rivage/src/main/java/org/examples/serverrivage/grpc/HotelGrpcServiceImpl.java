package org.examples.serverrivage.grpc;

import dto.*;
import io.grpc.Status;
import io.grpc.stub.StreamObserver;
import org.examples.hotel.grpc.*;
import org.examples.hotel.grpc.util.ErrorHandler;
import org.examples.server.rest.HotelRestService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * Implémentation gRPC du HotelService pour server-opera
 * Réutilise la logique métier existante via HotelRestService
 */
@Component
public class HotelGrpcServiceImpl extends HotelServiceGrpc.HotelServiceImplBase {

    private static final Logger logger = LoggerFactory.getLogger(HotelGrpcServiceImpl.class);

    @Autowired(required = false)
    private HotelRestService hotelService;

    @Value("${spring.application.name:server-opera}")
    private String serverId;

    private static final String HOTEL_ID = "rivage";

    // ==================== GetCatalog ====================

    @Override
    public void getCatalog(CatalogRequest request, StreamObserver<HotelCatalog> responseObserver) {
        try {
            logger.info("[gRPC] GetCatalog - hotel_id={}", request.getHotelId());

            if (hotelService == null) {
                logger.error("[gRPC] HotelRestService not available");
                responseObserver.onError(Status.UNAVAILABLE
                        .withDescription("Service not available")
                        .asRuntimeException());
                return;
            }

            // Récupérer le catalogue via le service REST existant
            CatalogDTO catalogDto = hotelService.getCatalog();

            // Convertir en Proto
            HotelCatalog catalog = ProtoMapper.toProtoCatalog(catalogDto, HOTEL_ID);

            logger.info("[gRPC] GetCatalog success - hotel={}", catalogDto.getName());

            responseObserver.onNext(catalog);
            responseObserver.onCompleted();

        } catch (Exception e) {
            logger.error("[gRPC] Error in getCatalog", e);
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }

    // ==================== SearchOffers ====================

    @Override
    public void searchOffers(SearchRequest request, StreamObserver<OffersResponse> responseObserver) {
        try {
            logger.info("[gRPC] SearchOffers - city={} arrival={} departure={} persons={} agency={}",
                    request.getCity(),
                    request.hasArrivalDate() ? request.getArrivalDate() : "null",
                    request.hasDepartureDate() ? request.getDepartureDate() : "null",
                    request.getNumPersons(),
                    request.getAgency());

            if (hotelService == null) {
                logger.error("[gRPC] HotelRestService not available");
                responseObserver.onError(Status.UNAVAILABLE
                        .withDescription("Service not available")
                        .asRuntimeException());
                return;
            }

            // Convertir la requête Proto en DTO
            SearchRequestDTO searchDto = ProtoMapper.fromProtoSearchRequest(request);

            // Rechercher via le service REST existant
            List<OfferDTO> offers = hotelService.searchOffers(searchDto);

            // Convertir la réponse en Proto
            OffersResponse response = ProtoMapper.toProtoOffersResponse(offers, request);

            logger.info("[gRPC] SearchOffers success - found {} offers", offers.size());

            responseObserver.onNext(response);
            responseObserver.onCompleted();

        } catch (Exception e) {
            logger.error("[gRPC] Error in searchOffers", e);
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }

    // ==================== MakeReservation ====================

    @Override
    public void makeReservation(ReservationRequest request, StreamObserver<Reservation> responseObserver) {
        try {
            logger.info("[gRPC] MakeReservation - hotel={} room={} client={} arrival={} departure={}",
                    request.getHotelId(),
                    request.getRoomId(),
                    request.getClientName(),
                    request.hasArrivalDate() ? request.getArrivalDate() : "null",
                    request.hasDepartureDate() ? request.getDepartureDate() : "null");

            if (hotelService == null) {
                logger.error("[gRPC] HotelRestService not available");
                responseObserver.onError(Status.UNAVAILABLE
                        .withDescription("Service not available")
                        .asRuntimeException());
                return;
            }

            // Convertir la requête Proto en DTO
            ReservationRequestDTO reservationDto = ProtoMapper.fromProtoReservationRequest(request);

            // Faire la réservation via le service REST existant
            ReservationConfirmationDTO confirmation = hotelService.makeReservation(reservationDto);

            if (confirmation == null) {
                logger.error("[gRPC] Reservation failed - no confirmation received");
                responseObserver.onError(Status.INTERNAL
                        .withDescription("Reservation failed")
                        .asRuntimeException());
                return;
            }

            // Convertir la confirmation en Proto
            Reservation reservation = ProtoMapper.toProtoReservation(confirmation, HOTEL_ID);

            logger.info("[gRPC] MakeReservation success - reservation_id={}", confirmation.getId());

            responseObserver.onNext(reservation);
            responseObserver.onCompleted();

        } catch (IllegalArgumentException e) {
            logger.error("[gRPC] Invalid argument in makeReservation", e);
            responseObserver.onError(Status.INVALID_ARGUMENT
                    .withDescription(e.getMessage())
                    .asRuntimeException());
        } catch (Exception e) {
            logger.error("[gRPC] Error in makeReservation", e);
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }

    // ==================== GetReservation ====================

    @Override
    public void getReservation(ReservationQuery request, StreamObserver<Reservation> responseObserver) {
        try {
            logger.info("[gRPC] GetReservation - reservation_id={} hotel_id={} email={}",
                    request.getReservationId(),
                    request.getHotelId(),
                    request.getClientEmail());

            // TODO: Implémenter la récupération de réservation quand le service sera disponible
            // Pour l'instant, retourner NOT_FOUND
            logger.warn("[gRPC] GetReservation not yet implemented");
            responseObserver.onError(Status.UNIMPLEMENTED
                    .withDescription("GetReservation not yet implemented")
                    .asRuntimeException());

        } catch (Exception e) {
            logger.error("[gRPC] Error in getReservation", e);
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }

    // ==================== CancelReservation ====================

    @Override
    public void cancelReservation(CancellationRequest request, StreamObserver<CancellationResponse> responseObserver) {
        try {
            logger.info("[gRPC] CancelReservation - reservation_id={} reason={}",
                    request.getReservationId(),
                    request.getReason());

            // TODO: Implémenter l'annulation quand le service sera disponible
            // Pour l'instant, retourner une réponse négative
            logger.warn("[gRPC] CancelReservation not yet implemented");

            CancellationResponse response = CancellationResponse.newBuilder()
                    .setSuccess(false)
                    .setMessage("CancelReservation not yet implemented")
                    .build();

            responseObserver.onNext(response);
            responseObserver.onCompleted();

        } catch (Exception e) {
            logger.error("[gRPC] Error in cancelReservation", e);
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }

    // ==================== Ping ====================

    @Override
    public void ping(PingRequest request, StreamObserver<PingResponse> responseObserver) {
        try {
            logger.debug("[gRPC] Ping - message={}", request.getMessage());

            PingResponse response = ProtoMapper.createPingResponse(
                    request.getMessage(),
                    serverId
            );

            responseObserver.onNext(response);
            responseObserver.onCompleted();

        } catch (Exception e) {
            logger.error("[gRPC] Error in ping", e);
            responseObserver.onError(ErrorHandler.toGrpcException(e));
        }
    }
}


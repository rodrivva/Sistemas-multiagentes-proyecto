// Agente Gestor de Cultivos (Chema)
// Integrado como Initiator del protocolo FIPA Recruiting para notificar incidencias
// al agente coordinador_de_incidencias (ag_incidencias).
// Agente Gestor de Cultivos (Chema)
// Integrado como Initiator del protocolo FIPA Recruiting para notificar incidencias
// al agente coordinador_de_incidencias (ag_incidencias).

/* Initial beliefs and rules */

// La ontología aportará perfil_cultivo(Cultivo, DuracionMs, RendimientoPorM2, Unidad)
// y condiciones_idoneas(Cultivo, Temperatura, Presion, Viento, Lluvia, Humedad, Regado).
/* Initial goals */

!start.

/* Plans */

+!start : true
    <- .print("[GestorCultivos] Agente gestor_de_cultivos iniciado.");
       lookupArtifact("parcela1", Parcela);
       lookupArtifact("riego1", Riego);
       linkArtifacts(Parcela, "riego-port", Riego);
       // Espera breve para que los agentes resolutores se registren en el DF
       .wait(1000);
       // --- Bloque de prueba del protocolo FIPA Recruiting ---
       // (Chema puede sustituir estas llamadas por los disparadores reales al arar/sembrar/regar)
       !suscribir_meteorologia;
       !notificar_incidencia(inc_1, averia_maquinaria, detalles(tractor1, parcela1));
       .wait(1000);
       !notificar_incidencia(inc_2, sequia, detalles(parcela1, humedad_baja));
       .wait(1000);
       !notificar_incidencia(inc_3, incidencia_desconocida, detalles(parcela1, sin_proveedor)).

// ============================================================================
// Reacciones a los resultados del protocolo FIPA Recruiting
// ============================================================================

+!suscribir_meteorologia
    <- .df_subscribe("meteorologia");
       .send(ag_ambiente, subscribe, meteorologia);
       .print("[GestorCultivos] se ha suscrito en el canal de meteorologia").


+!kqml_received(Proveedor, inform, estado_meteorologia(S), _MsgId)
    <- -status(_);
       +status(S);
       .print("[GestorCultivos] Estado recibido de ", Proveedor, ": ", S).

+!kqml_received(Proveedor, inform,
                medicion_meteorologica(T, P, V, Ll, H), _MsgId)
    <- -medicion(_, _, _, _, _);
       +medicion(T, P, V, Ll, H);
       .print("[GestorCultivos] Medición recibida de ", Proveedor).

+incidencia_asignada(Id, AgenteReclutado)
    <- .print("[GestorCultivos] Incidencia ", Id, " asignada a ", AgenteReclutado, ".").

+incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
    <- .print("[GestorCultivos] Incidencia ", Id, " (", Tipo, ") resuelta por ", Resolutor, " -> ", Resultado).

+incidencia_fallida(Id, Motivo)
    <- .print("[GestorCultivos] No se pudo resolver la incidencia ", Id, ". Motivo: ", Motivo).

{ include("inc/cosecha_iniciador.asl") }
{ include("inc/monitor_cultivos.asl") }
{ include("inc/fipa_recruiting_initiator.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }

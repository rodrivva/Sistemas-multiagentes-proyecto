// Agente Gestor de Cultivos (Chema)
// Integrado como Initiator del protocolo FIPA Recruiting para notificar incidencias
// al agente coordinador_de_incidencias (ag_incidencias).

/* Initial beliefs and rules */

{ include("inc/ontologia_cultivos.asl") }
!start.

/* Plans */

+!start : true
    <- .print("[GestorCultivos] Agente gestor_de_cultivos iniciado.");
       .df_register("postor_subasta");
       // El gestor recibe el clima para todas las parcelas que tiene enfocadas.
       lookupArtifact("parcela1", Parcela);
       lookupArtifact("riego1", Riego);
       linkArtifacts(Parcela, "riego-port", Riego);
       // Revisa también las parcelas que ya estaban vacías al iniciar.
       !!revisar_siembra;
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


+incidencia_asignada(Id, AgenteReclutado)
    <- .print("[GestorCultivos] Incidencia ", Id, " asignada a ", AgenteReclutado, ".").

+incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
    <- .print("[GestorCultivos] Incidencia ", Id, " (", Tipo, ") resuelta por ", Resolutor, " -> ", Resultado).

+incidencia_fallida(Id, Motivo)
    <- .print("[GestorCultivos] No se pudo resolver la incidencia ", Id, ". Motivo: ", Motivo).

{ include("inc/subasta_inglesa_participante.asl") } //Para meterle toda la información de subasta_inglesa
{ include("inc/cosecha_iniciador.asl") }
{ include("inc/siembra_iniciador.asl") }
{ include("inc/monitor_cultivos.asl") }
{ include("inc/control_riego.asl") }
{ include("inc/fipa_recruiting_initiator.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }

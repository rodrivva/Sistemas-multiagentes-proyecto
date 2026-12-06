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

mi_urgencia(_, _, U) :- urgencia(U).
mi_urgencia(_, _, 50) :- not urgencia(_). //X si alguna vez lo creo y no tiene urgencia en jcm o yks


!start.

/* Plans */

+!start : true
    <- .print("[GestorCultivos] Agente gestor_de_cultivos iniciado.");
    .df_register("postor_subasta"); //Nos registramos en páginas amarillas DF=Directory Facilitator
    //Así todos agentes se registran como postores
    if(.my_name(ag_cultivo)){ //Para que no de problemas pq hay 3 agentes cultivo y si no está, se lanzarían todos y movidas en q no quiero meterme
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
       !notificar_incidencia(inc_3, incidencia_desconocida, detalles(parcela1, sin_proveedor))}.

// ============================================================================
// Reacciones a los resultados del protocolo FIPA Recruiting
// ============================================================================

+!suscribir_meteorologia
    <- .df_subscribe("meteorologia");
       .send(ag_ambiente, subscribe, meteorologia);
       .print("[GestorCultivos] se ha suscrito en el canal de meteorologia").


+!kqml_received(Proveedor, inform, estado_meteorologia(S), _MsgId)
    <- -status(_);
       +status(S).

+!kqml_received(Proveedor, inform,
                medicion_meteorologica(T, P, V, Ll, H), _MsgId)
    <- -medicion(_, _, _, _, _);
       +medicion(T, P, V, Ll, H).

+incidencia_asignada(Id, AgenteReclutado)
    <- .print("[GestorCultivos] Incidencia ", Id, " asignada a ", AgenteReclutado, ".").

+incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
    <- .print("[GestorCultivos] Incidencia ", Id, " (", Tipo, ") resuelta por ", Resolutor, " -> ", Resultado).

+incidencia_fallida(Id, Motivo)
    <- .print("[GestorCultivos] No se pudo resolver la incidencia ", Id, ". Motivo: ", Motivo).

+subasta_ganada(SubastaId, Recurso, PrecioFinal)
    <- .print("[GestorCultivos] GANE la subasta ", SubastaId, "por ", Recurso, " con urgencia ", PrecioFinal).


+subasta_perdida(SubastaId, Recurso, Ganador, PrecioFinal)
    <- .print("[GestorCultivos] PERDÍ la subasta ", SubastaId, "por ", Recurso, " ganador es ", Ganador, " precio=",PrecioFinal).


{ include("inc/subasta_inglesa_participante.asl") } //Para meterle toda la información de subasta_inglesa
{ include("inc/cosecha_iniciador.asl") }
{ include("inc/monitor_cultivos.asl") }
{ include("inc/fipa_recruiting_initiator.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }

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
       .df_register("postor_subasta"). //Nos registramos en páginas amarillas DF=Directory Facilitator

// ============================================================================
// Planes organizacionales (MOISE / ORA4MAS)
// ============================================================================

+!vincular_monitorizacion[scheme(S), source(self)]
    <- .print("[GestorCultivos/Org] Ejecutando meta vincular_monitorizacion en esquema ", S);
       if (.my_name(ag_cultivo)) {
           ?joined(w, WId);
           lookupArtifact("parcela1", Parcela)[wid(WId)];
           lookupArtifact("riego1", Riego)[wid(WId)];
           linkArtifacts(Parcela, "riego-port", Riego)[wid(WId)];
           !suscribir_meteorologia
       }.

+!supervisar_ciclo_cultivo[scheme(S), source(self)]
    <- .print("[GestorCultivos/Org] Ejecutando meta supervisar_ciclo_cultivo en esquema ", S);
       if (.my_name(ag_cultivo)) {
           !evaluar_parcelas;
           !!probar_incidencias
       }.

+!probar_incidencias
    <- // --- Bloque de prueba del protocolo FIPA Recruiting ---
       // (Chema puede sustituir estas llamadas por los disparadores reales al arar/sembrar/regar)
       !notificar_incidencia(inc_1, averia_maquinaria, detalles(tractor1, parcela1));
       .wait(1000);
       !notificar_incidencia(inc_2, sequia, detalles(parcela1, humedad_baja));
       .wait(1000);
       !notificar_incidencia(inc_3, incidencia_desconocida, detalles(parcela1, sin_proveedor)).

// Instanciacion dinamica del esquema cosecha_parcela al iniciar una solicitud de cosecha
+solicitud_pendiente(cosecha(N), Parcela, _Cultivo, _Requisitos)
    : group(expl1, explotacion, GrId) & joined(o, OrgWId)
    <- .concat("sch_cosecha_", N, SchStr);
       .term2string(SchName, SchStr);
       createScheme(SchName, cosecha_parcela, SchId)[wid(OrgWId)];
       focus(SchId)[wid(OrgWId)];
       addScheme(SchName)[artifact_id(GrId)];
       .print("[GestorCultivos/Org] Esquema dinamico ", SchName, " creado para ", Parcela).

+!solicitar_recursos_cosecha[scheme(S), source(self)]
    <- .print("[GestorCultivos/Org] Meta solicitar_recursos_cosecha cumplida en esquema ", S).

+!cosechar_parcela[scheme(S), source(self)]
    <- .print("[GestorCultivos/Org] Meta cosechar_parcela cumplida en esquema ", S).

// ============================================================================
// Reacciones a los resultados del protocolo FIPA Recruiting
// ============================================================================

+!suscribir_meteorologia : play(AgAmb, supervisor_ambiental, _)
    <- .df_subscribe("meteorologia");
       .send(AgAmb, subscribe, meteorologia);
       .print("[GestorCultivos] se ha suscrito en el canal de meteorologia con ", AgAmb).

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

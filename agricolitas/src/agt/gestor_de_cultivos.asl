// Agente Gestor de Cultivos (Chema)
// Integrado como Initiator del protocolo FIPA Recruiting para notificar incidencias
// al agente coordinador_de_incidencias (ag_incidencias).

/* Initial beliefs and rules */

{ include("inc/ontologia_cultivos.asl") }
!start.

/* Plans */

+!start : true
    <- .print("[GestorCultivos] Agente gestor_de_cultivos iniciado.");
       .df_register("postor_subasta"). // Registro en el Directory Facilitator.


// ============================================================================
// Planes organización
// ============================================================================

+!vincular_monitorizacion[scheme(S), source(self)]
    <- .print("Ejecutando vincular_monitorizacion en esquema ", S);
       if (.my_name(ag_cultivo)) {
           !suscribir_meteorologia
       }.

+!supervisar_ciclo_cultivo[scheme(S), source(self)]
    <- .print("Ejecutando supervisar_ciclo_cultivo en esquema ", S);
       if (.my_name(ag_cultivo)) {
           !evaluar_parcelas;
           !!probar_incidencias
       }.

// Hecho por Chema: recuperar también parcelas ya maduras al iniciar la supervisión.
+!evaluar_parcelas
    <- !revisar_cosecha;
       !revisar_siembra;
       for (P::id(_)) { !evaluar_riego(P) }.

// La vinculación ya se realizó en el objetivo organizativo anterior.
+!probar_incidencias
    <- if (.my_name(ag_cultivo)) {
           .wait(1000);
           !notificar_incidencia(inc_1, averia_maquinaria, detalles(tractor1, parcela1));
           .wait(1000);
           !notificar_incidencia(inc_2, sequia, detalles(parcela1, humedad_baja));
           .wait(1000);
           !notificar_incidencia(inc_3, incidencia_desconocida, detalles(parcela1, sin_proveedor))
       }.

// Esquema dinamico cosecha_parcela al iniciar solicitud de cosecha
+solicitud_pendiente(cosecha(N), Parcela, _Cultivo, _Requisitos)
    : group(expl1, explotacion, GrId) & joined(o, OrgWId)
    <- .concat("sch_cosecha_", N, SchStr);
       .term2string(SchName, SchStr);
       createScheme(SchName, cosecha_parcela, SchId)[wid(OrgWId)];
       focus(SchId)[wid(OrgWId)];
       addScheme(SchName)[artifact_id(GrId)];
       .print("Esquema dinamico ", SchName, " creado para ", Parcela).

+!solicitar_recursos_cosecha[scheme(S), source(self)]
    <- .print("solicitar_recursos_cosecha cumplida en ", S).

+!cosechar_parcela[scheme(S), source(self)]
    <- .print("cosechar_parcela cumplida en ", S).

// ============================================================================
// Reacciones a los resultados del protocolo FIPA Recruiting
// ============================================================================

+!suscribir_meteorologia : play(AgAmb, supervisor_ambiental, _)
    <- .df_subscribe("meteorologia");
       .send(AgAmb, subscribe, meteorologia);
       .print("Suscrito al canal de meteorologia con ", AgAmb).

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
// Hecho por Chema: una espera independiente por reserva, fuera de planes atómicos.
+!temporizar_labor(Tipo,Id,P,C,L)
    <- ?P::area(Area);
       ?duracion_labor(Tipo,Area,L,Equipos,Seg);
       .time(H,M,S);
       +labor_en_curso(Id,P,Tipo,C,L,Equipos,hora(H,M,S),Seg);
       .term2string(Id,Clave);
       .concat(P," · ",Equipos," equipo(s) · ",Seg," s",Detalle);
       monitor::registrarEvento(Clave,Detalle);
       .wait(Seg * 1000).

{ include("inc/cosecha_iniciador.asl") }
{ include("inc/siembra_iniciador.asl") }
{ include("inc/monitor_cultivos.asl") }
{ include("inc/control_riego.asl") }
{ include("inc/fipa_recruiting_initiator.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }

// Hecho por Chema: cada parcela se habilita tras la confirmación de ambos gestores.
+monitor::alta_parcela(K,Nombre,Id,"cultivos")
    <- !enfocar_alta(K,Nombre,Id).

+monitor::alta_parcela(_,Nombre,_,"lista")
    <- .term2string(P,Nombre);
       +parcela_habilitada(P);
       !refrescar_parcela(P);
       !evaluar_riego(P);
       !intentar_siembra(P).

{ include("inc/enfocar_parcela.asl") }

// Agente Gestor de Cultivos (Chema)
// Integrado como Initiator del protocolo FIPA Recruiting para notificar incidencias
// al agente coordinador_de_incidencias (ag_incidencias).

/* Initial beliefs and rules */

puede_resolver(reinicio_parcela, _) :- .my_name(ag_cultivo). //puedo resolver una incidencia del tipo

{ include("inc/ontologia_cultivos.asl") }
!start. 

/* Plans */

+!start : true //inicio del agente
    <- .print("[GestorCultivos] Agente gestor_de_cultivos iniciado.");
       .df_register("postor_subasta"). // Registro en el Directory Facilitator.


// ============================================================================
// Planes organización
// ============================================================================

+!vincular_monitorizacion[scheme(S), source(self)]
    <- .print("Ejecutando vincular_monitorizacion en esquema ", S);
       if (.my_name(ag_cultivo)) {
           .df_register("incidencia(reinicio_parcela)");
           !suscribir_meteorologia
       }.

+!supervisar_ciclo_cultivo[scheme(S), source(self)]
    <- .print("Ejecutando supervisar_ciclo_cultivo en esquema ", S);
       if (.my_name(ag_cultivo)) {
           !evaluar_parcelas
           // !!probar_incidencias
       }.

// Hecho por Chema: recuperar también parcelas ya maduras al iniciar la supervisión.
+!evaluar_parcelas
    <- !revisar_cosecha;
       !revisar_siembra;
       for (P::id(_)) { !evaluar_riego(P) }.

// Bloque de prueba inicial comentado para priorizar las incidencias de catastrofes
// +!probar_incidencias
//     <- if (.my_name(ag_cultivo)) {
//            .wait(1000);
//            !notificar_incidencia(inc_1, averia_maquinaria, detalles(tractor1, parcela1));
//            .wait(1000);
//            !notificar_incidencia(inc_2, sequia, detalles(parcela1, humedad_baja));
//            .wait(1000);
//            !notificar_incidencia(inc_3, incidencia_desconocida, detalles(parcela1, sin_proveedor))
//        }.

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

{ include("inc/descubrir_mediciones.asl") }

+incidencia_asignada(Id, AgenteReclutado)
    <- .print("[GestorCultivos] Incidencia ", Id, " asignada a ", AgenteReclutado, ".").

+incidencia_resuelta(Id, sequia, Resultado, Resolutor)
    : incidencia_parcela(Id, Objetivo)
    <- -incidencia_parcela(Id, Objetivo);
       .print("[GestorCultivos] Incidencia ", Id, " (sequia) resuelta por ", Resolutor, " -> ", Resultado);
       .term2string(P, Objetivo);
       P::setCaudalRiego(45.0);
       !evaluar_riego(P).

+incidencia_resuelta(Id, plaga, Resultado, Resolutor)
    : incidencia_parcela(Id, Objetivo)
    <- -incidencia_parcela(Id, Objetivo);
       .print("[GestorCultivos] Incidencia ", Id, " (plaga) resuelta por ", Resolutor, " -> ", Resultado, ". Solicitando fumigacion...");
       .concat(Id, "_fum", IdFumStr);
       .term2string(IdFum, IdFumStr);
       +incidencia_parcela(IdFum, Objetivo);
       !notificar_incidencia(IdFum, fumigacion, detalles(Objetivo, plaga_gamusinos)).

+incidencia_resuelta(Id, fumigacion, Resultado, Resolutor)
    : incidencia_parcela(Id, Objetivo)
    <- -incidencia_parcela(Id, Objetivo);
       .print("[GestorCultivos] Incidencia ", Id, " (fumigacion) resuelta por ", Resolutor, " -> ", Resultado);
       .term2string(P, Objetivo);
       P::recuperarDePlaga.

+incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
    <- .print("[GestorCultivos] Incidencia ", Id, " (", Tipo, ") resuelta por ", Resolutor, " -> ", Resultado).

+incidencia_fallida(Id, Motivo)
    <- if (incidencia_parcela(Id, _)) { -incidencia_parcela(Id, _) }
       .print("[GestorCultivos] No se pudo resolver la incidencia ", Id, ". Motivo: ", Motivo).

// ============================================================================
// Reacciones y resolucion frente al artefacto Catastrofes
// ============================================================================

+cat::catastrofe_ocurrida(Ronda, "sequia_extrema", _Media, Objetivo)
    : .my_name(ag_cultivo) & Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_sequia", IdStr);
       .term2string(Id, IdStr);
       +incidencia_parcela(Id, Objetivo);
       !notificar_incidencia(Id, sequia, detalles(Objetivo, sequia_extrema)).

+cat::catastrofe_ocurrida(Ronda, "plaga_gamusinos", _Media, Objetivo)
    : .my_name(ag_cultivo) & Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_plaga", IdStr);
       .term2string(Id, IdStr);
       +incidencia_parcela(Id, Objetivo);
       !notificar_incidencia(Id, plaga, detalles(Objetivo, plaga_gamusinos)).

+!ejecutar_resolucion(Id, reinicio_parcela, detalles(Objetivo, _Motivo), Solicitante)
    <- .print("[GestorCultivos] Recuperando y reiniciando parcela (", Id, "): ", Objetivo);
       if (.string(Objetivo)) { .term2string(P, Objetivo) } else { P = Objetivo }
       P::habilitarCultivo;
       P::arar;
       !finalizar_incidencia(Id, reinicio_parcela, Solicitante, parcela_reiniciada_y_arada).

+!calcular_voto_catastrofe(_Ronda, Opciones, Voto)
    <- .random(Z);
       if (urgencia(U) & U >= 80) { Sesgo = 5 } else { Sesgo = 0 }
       Riesgo = math.max(0, math.min(100, math.floor(Z * 101) + Sesgo));
       ?elegir_voto(Opciones, Riesgo, Voto).

// ============================================================================
// Reacciones y resolucion frente al artefacto Catastrofes
// ============================================================================

+cat::catastrofe_ocurrida(Ronda, "sequia_extrema", _Media, Objetivo)
    : .my_name(ag_cultivo) & Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_sequia", IdStr);
       .term2string(Id, IdStr);
       +incidencia_parcela(Id, Objetivo);
       !notificar_incidencia(Id, sequia, detalles(Objetivo, sequia_extrema)).

+cat::catastrofe_ocurrida(Ronda, "plaga_gamusinos", _Media, Objetivo)
    : .my_name(ag_cultivo) & Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_plaga", IdStr);
       .term2string(Id, IdStr);
       +incidencia_parcela(Id, Objetivo);
       !notificar_incidencia(Id, plaga, detalles(Objetivo, plaga_gamusinos)).

+!ejecutar_resolucion(Id, reinicio_parcela, detalles(Objetivo, _Motivo), Solicitante)
    <- .print("[GestorCultivos] Recuperando y reiniciando parcela (", Id, "): ", Objetivo);
       if (.string(Objetivo)) { .term2string(P, Objetivo) } else { P = Objetivo }
       P::habilitarCultivo;
       P::arar;
       !finalizar_incidencia(Id, reinicio_parcela, Solicitante, parcela_reiniciada_y_arada).

+!calcular_voto_catastrofe(_Ronda, Opciones, Voto)
    <- .random(Z);
       if (urgencia(U) & U >= 80) { Sesgo = 5 } else { Sesgo = 0 }
       Riesgo = math.max(0, math.min(100, math.floor(Z * 101) + Sesgo));
       ?elegir_voto(Opciones, Riesgo, Voto).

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
{ include("inc/fipa_recruiting_participant.asl") }
{ include("inc/votacion_catastrofes.asl") }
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

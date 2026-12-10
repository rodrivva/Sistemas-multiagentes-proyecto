// Agente Gestor de Recursos (Guillermo)

/* Initial beliefs and rules */
// Hecho por Chema: requisitos compartidos para validar cultivo y superficie.
{ include("inc/ontologia_cultivos.asl") }

// Reglas de disponibilidad/medios para aceptar incidencias reclutadas
// (Guillermo puede refinar estas reglas consultando propiedades observables de Maquinaria/Material)
puede_resolver(averia_maquinaria, _)   :- not ocupado_reparacion.
puede_resolver(falta_recursos, _)      :- true.
puede_resolver(mantenimiento, _)       :- true.
puede_resolver(problema_riego, _)      :- true.
puede_resolver(fumigacion, _)          :- fumigadora::status("operativa") & fumigadora::disponibles(D) & D > 0.
puede_resolver(desescombro_parcela, _) :- excavadora::status("operativa") & excavadora::disponibles(D) & D > 0.

/* Initial goals */

!start.

/* Plans */

+!start : true
    <- .print("Agente gestor_de_recursos iniciado").

// ============================================================================
// Planes organización
// ============================================================================

+!inicializar_recursos[scheme(S), source(self)]
    <- .print("Ejecutando inicializar_recursos en esquema ", S);
       .df_register("incidencia(averia_maquinaria)");
       .df_register("incidencia(falta_recursos)");
       .df_register("incidencia(mantenimiento)");
       .df_register("incidencia(problema_riego)");
       .df_register("incidencia(fumigacion)");
       .df_register("incidencia(desescombro_parcela)");
       .print("Iniciado y registrado en DF para incidencias de recursos y maquinaria.");
       !!iniciar_subasta_inicial.

+!iniciar_subasta_inicial
    <- .wait(1500);
       !subastar_tractor(sub_tractor_1).

+!reservar_recursos_cosecha[scheme(S), source(self)]
    <- .print("reservar_recursos_cosecha cumplida en ", S).

//SUBASTA INGLESA para asignacion del tractor
+!subastar_tractor(SubastaId): tractor::status("operativa") & tractor::disponibles(D) & D > 0
    <- ?precio_inicial(PrecioInicial);
       ?incremento_subasta(Incremento);
       ?timeout_subasta(TimeoutMs);
       .print("[GestorRecursos] Tractor disponible (", D, " uds). Lanzando subasta ", SubastaId, "...");
       !iniciar_subasta(SubastaId, tractor1, PrecioInicial, Incremento, TimeoutMs).

+!subastar_tractor(SubastaId)
    <- .print("[GestorRecursos] No se puede iniciar subasta ", SubastaId, ": tractor no disponible o en mantenimiento.").

+subasta_finalizada(SubastaId, tractor1, Ganador, PrecioFinal)
    : Ganador \== ninguno
    <- tractor::reservar;
       ?tractor::disponibles(Restantes);
       .print("[GestorRecursos] Subasta ", SubastaId, " cerrada: tractor1 reservado para ",
              Ganador, " (precio=", PrecioFinal, "). Tractores disponibles ahora=", Restantes).

+subasta_finalizada(SubastaId, tractor1, ninguno, _)
    <- .print("[GestorRecursos] Subasta ", SubastaId, " cerrada sin pujas (desierta).").

// ============================================================================
// Planes de resolucion de incidencias (invocados tras aceptar REQUEST)
// ============================================================================

+!ejecutar_resolucion(Id, averia_maquinaria, detalles(Objetivo, Motivo), Solicitante)
    <- .print("[GestorRecursos] Resolviendo averia de maquinaria (", Id, "): ", Objetivo, " (", Motivo, ")");
       !reparar_maquinaria_objetivo(Objetivo);
       .wait(400);
       !finalizar_incidencia(Id, averia_maquinaria, Solicitante, maquinaria_reparada).

+!ejecutar_resolucion(Id, averia_maquinaria, Detalles, Solicitante)
    <- .print("[GestorRecursos] Resolviendo averia de maquinaria (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, averia_maquinaria, Solicitante, maquinaria_reparada).

+!reparar_maquinaria_objetivo(Objetivo)
    : joined(w, WId)
    <- if (.string(Objetivo)) { ObjStr = Objetivo } else { .term2string(Objetivo, ObjStr) }
       lookupArtifact(ObjStr, MaqId)[wid(WId)];
       hacerMantenimiento[artifact_id(MaqId)];
       .print("[GestorRecursos] Mantenimiento completado en ", ObjStr, " -> operativa.").
-!reparar_maquinaria_objetivo(Objetivo)[error_msg(Msg)]
    <- .print("[GestorRecursos] Aviso al reparar ", Objetivo, ": ", Msg).

+!calcular_voto_catastrofe(_Ronda, Opciones, Voto)
    <- .random(Z);
       if (tractor::status("mantenimiento")) { Sesgo = 10 } else { Sesgo = 0 }
       Riesgo = math.max(0, math.min(100, math.floor(Z * 101) + Sesgo));
       ?elegir_voto(Opciones, Riesgo, Voto).

+!ejecutar_resolucion(Id, falta_recursos, Detalles, Solicitante)
    <- .print("[GestorRecursos] Suministrando recursos faltantes (", Id, "): ", Detalles);
       // TODO (Guillermo): reservar/asignar material o semillas disponibles
       .wait(400);
       !finalizar_incidencia(Id, falta_recursos, Solicitante, recursos_asignados).

+!ejecutar_resolucion(Id, mantenimiento, Detalles, Solicitante)
    <- .print("[GestorRecursos] Ejecutando mantenimiento preventivo (", Id, "): ", Detalles);
       // TODO (Guillermo): invocar hacerMantenimiento en el artefacto de maquinaria
       .wait(400);
       !finalizar_incidencia(Id, mantenimiento, Solicitante, mantenimiento_completado).

+!usar_maquinaria_en_parcela(Id, MaqNs, Objetivo, Km)
    <- if (.string(Objetivo)) { .term2string(P, Objetivo) } else { P = Objetivo }
       if (P::area(AreaParcela)) { Area = AreaParcela } else { Area = 5000.0 }
       ?km_por_parcela(MaqNs, Area, Km);
       MaqNs::reservar;
       +maquinaria_en_uso_incidencia(Id, MaqNs);
       .print("[GestorRecursos] ", MaqNs, " reservada para ", Objetivo, " (area=", Area, " m2 -> ", Km, " km).");
       .wait(400);
       MaqNs::recorrer(Km);
       ?MaqNs::km_recorridos(KmTotal);
       ?MaqNs::status(EstadoMaq);
       MaqNs::liberar;
       -maquinaria_en_uso_incidencia(Id, MaqNs);
       .print("[GestorRecursos] ", MaqNs, " liberada tras recorrer ", Km, " km (total=", KmTotal, " km, estado=", EstadoMaq, ").");
       if (EstadoMaq == "mantenimiento") {
           .print("[GestorRecursos] AVISO: ", MaqNs, " ha alcanzado el limite de kilometros y requiere mantenimiento.")
       }.

-!usar_maquinaria_en_parcela(Id, MaqNs, Objetivo, _)[error_msg(Msg)]
    <- if (maquinaria_en_uso_incidencia(Id, MaqNs)) {
           -maquinaria_en_uso_incidencia(Id, MaqNs);
           MaqNs::liberar
       }
       .print("[GestorRecursos] Error usando ", MaqNs, " en ", Objetivo, ": ", Msg);
       .fail.

+!ejecutar_resolucion(Id, fumigacion, detalles(Objetivo, Motivo), Solicitante)
    <- .print("[GestorRecursos] Ejecutando fumigacion (", Id, ") en ", Objetivo, " (", Motivo, ")");
       !usar_maquinaria_en_parcela(Id, fumigadora, Objetivo, Km);
       !finalizar_incidencia(Id, fumigacion, Solicitante, parcela_fumigada(Km)).

-!ejecutar_resolucion(Id, fumigacion, _Detalles, Solicitante)
    <- !fallar_incidencia(Id, fumigacion, Solicitante, fumigadora_no_disponible).

+!ejecutar_resolucion(Id, desescombro_parcela, detalles(Objetivo, Motivo), Solicitante)
    <- .print("[GestorRecursos] Ejecutando desescombro con excavadora (", Id, ") en ", Objetivo, " (", Motivo, ")");
       !usar_maquinaria_en_parcela(Id, excavadora, Objetivo, Km);
       !finalizar_incidencia(Id, desescombro_parcela, Solicitante, parcela_desescombrada(Km)).

-!ejecutar_resolucion(Id, desescombro_parcela, _Detalles, Solicitante)
    <- !fallar_incidencia(Id, desescombro_parcela, Solicitante, excavadora_no_disponible).

+!ejecutar_resolucion(Id, problema_riego, detalles(Objetivo, Motivo), Solicitante)
    : excavadora::status("operativa") & excavadora::disponibles(D) & D > 0
    <- .print("[GestorRecursos] Reparando conduccion de riego con excavadora (", Id, ") en ", Objetivo, " (", Motivo, ")");
       !usar_maquinaria_en_parcela(Id, excavadora, Objetivo, Km);
       !finalizar_incidencia(Id, problema_riego, Solicitante, equipo_riego_revisado_con_excavadora(Km)).

+!ejecutar_resolucion(Id, problema_riego, Detalles, Solicitante)
    <- .print("[GestorRecursos] Revisando suministro/equipo de riego (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, problema_riego, Solicitante, equipo_riego_revisado).

{ include("inc/subasta_inglesa_iniciador.asl") }
{ include("inc/cosecha_participante.asl") }
// Hecho por Chema: reserva, compensación y cierre del proceso de siembra.
{ include("inc/siembra_participante.asl") }
{ include("inc/fipa_recruiting_participant.asl") }
{ include("inc/votacion_catastrofes.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }

// Hecho por Chema: preparar el acceso al inventario común para cada parcela.
+monitor::alta_parcela(K,Nombre,Id,"recursos")
    <- !enfocar_alta(K,Nombre,Id).
{ include("inc/enfocar_parcela.asl") }

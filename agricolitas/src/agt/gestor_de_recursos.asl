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


instancia_maquina(tractor, tractor).
instancia_maquina(tractor, tractor2).
instancia_maquina(tractor, tractor3).

instancias_tipo(Tipo, Lista) :- .findall(Ns, instancia_maquina(Tipo, Ns), L) & L \== [] & Lista = L. //Dado tipo, devuelve donde debe 
                                                                                                     //buscar, devuelve [tractor1, tractor2,...]
instancias_tipo(Tipo, [Tipo]) :- not instancia_maquina(Tipo, _).



sumar_lista([], 0). // Suma las unidades libres de todas las instancias de un mismo tipo (tractor1 + tractor2 + tractor3)
                    // para saber si hay suficientes máquinas antes de aceptar una siembra o cosecha.
sumar_lista([H|T], S) :- sumar_lista(T, R) & S = H + R.

maquinaria_monitoreada(tractor).
maquinaria_monitoreada(tractor2).
maquinaria_monitoreada(tractor3).
maquinaria_monitoreada(arado).
maquinaria_monitoreada(cosechadora).
maquinaria_monitoreada(remolque).
maquinaria_monitoreada(abonadora).

material_monitoreado(semilla_maiz).
material_monitoreado(semilla_trigo).
material_monitoreado(semilla_cebada).
material_monitoreado(azada).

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
       !refrescar_inventario_gui;
       !!iniciar_subasta_inicial.

+!iniciar_subasta_inicial
    <- .wait(1500);
       !subastar_tractor(sub_tractor_1).

+!reservar_recursos_cosecha[scheme(S), source(self)]
    <- .print("reservar_recursos_cosecha cumplida en ", S).

//SUBASTA INGLESA para asignacion del tractor. Prereservamos para evitar condición de carrera
@subastar_tractor_plan[atomic]
+!subastar_tractor(SubastaId): instancia_maquina(tractor, Ns) & Ns::status("operativa") & Ns::disponibles(D) & D > 0
    <- Ns::reservar;
       +subasta_tractor_asignado(SubastaId, Ns);
       ?precio_inicial(PrecioInicial);
       ?incremento_subasta(Incremento);
       ?timeout_subasta(TimeoutMs);
       .print("[GestorRecursos] Tractor ", Ns, " pre-reservado. Lanzando subasta ", SubastaId, "...");
       !iniciar_subasta(SubastaId, Ns, PrecioInicial, Incremento, TimeoutMs).

+!subastar_tractor(SubastaId)
    <- .print("[GestorRecursos] No se puede iniciar subasta ", SubastaId, ": tractor no disponible o en mantenimiento.");
    .concat("[", SubastaId, "] No se puede iniciar: tractor no disponible o en mantenimiento.", MsgGui);
    subasta::logSubasta(MsgGui).

-!subastar_tractor(SubastaId)[error_msg(Msg)]
    <- .print("[GestorRecursos] Error al preparar subasta ", SubastaId, ": ", Msg).

+subasta_finalizada(SubastaId, Recurso, Ganador, PrecioFinal): Ganador \== ninguno & subasta_tractor_asignado(SubastaId, Ns)
    <- .print("[GestorRecursos] Subasta ", SubastaId, " cerrada: ", Recurso, " asignado a ",Ganador, " (precio=", PrecioFinal, ").");
       .concat("[", SubastaId, "] ", Recurso, " asignado a ", Ganador, " (uso en curso)", MsgGui);
       subasta::logSubasta(MsgGui);
       !!liberar_tractor_subasta(SubastaId, Ns, Recurso, Ganador).

+subasta_finalizada(SubastaId, Recurso, ninguno, _): subasta_tractor_asignado(SubastaId, Ns)
    <- -subasta_tractor_asignado(SubastaId, Ns);
       Ns::liberar;
       .print("[GestorRecursos] Subasta ", SubastaId, " desierta: ", Recurso, " liberado.");
       .concat("[", SubastaId, "] Desierta -> ", Recurso, " liberado.", MsgGui);
       subasta::logSubasta(MsgGui).

+!liberar_tractor_subasta(SubastaId, Ns, Recurso, Ganador)
    <- .wait(10000);
       -subasta_tractor_asignado(SubastaId, Ns);
       Ns::liberar;
       .print("[GestorRecursos] ", Ganador, " termino su labor: ", Recurso, " liberado.");
       .concat("[", SubastaId, "] ", Recurso, " liberado tras uso de ", Ganador, ".", MsgGui);
       subasta::logSubasta(MsgGui).



+!reservar_por_tipo(_Id, _Tipo, 0) : true <- true. //Caso base de recursión. Si quedan 0 éxito
+!reservar_por_tipo(Id, Tipo, N): N > 0 & instancias_tipo(Tipo, Lista) & .member(Ns, Lista) & Ns::status("operativa") & Ns::disponibles(D) & D > 0
                        //Si hay disponible, si coincide el tipo, si es miembro de la lista y si está operativa 
    <- Tomar = math.min(N, D); //Elige cuantas unidades pilla del Device
       Ns::reservar(Tomar);
       +unidad_reservada_ns(Id, Tipo, Ns, Tomar); //Apunta cuantas unidades coge la petición Id para saber a quien devolverlo
       Resto = N - Tomar; //Calcula las unidades q faltan x reservar
       !reservar_por_tipo(Id, Tipo, Resto).
+!reservar_por_tipo(_Id, Tipo, N) : N > 0
    <- .fail. //X si aca

+!liberar_por_tipo(Id, Tipo)
    <- for (unidad_reservada_ns(Id, Tipo, Ns, Tomar)) {
           Ns::liberar(Tomar);
           -unidad_reservada_ns(Id, Tipo, Ns, Tomar);
       }.


+Ns::km_recorridos(Km): Ns::km_mantenimiento(Max) & Max > 0 & Km >= Max * 0.85 //Se le hace el mantenimiento si está al 85%
      & Ns::disponibles(D) & D > 0
    <- .print("[GestorRecursos] Mantenimiento preventivo en ", Ns, " (", Km, "/", Max, " km).");
       Ns::hacerMantenimiento.

+Ns::disponibles(D) : D > 0 & Ns::km_recorridos(Km) & Ns::km_mantenimiento(Max) & Max > 0 //Si se alcanzan los km de mantenimiento mientras trabaja, se lleva cuando termine su tarea
      & (Km >= Max * 0.85 | Ns::status("mantenimiento"))
    <- .print("[GestorRecursos] Mantenimiento preventivo al liberar ", Ns, " (", Km, "/", Max, " km).");
       Ns::hacerMantenimiento.



// Actualizacion en tiempo real de la pestaña Inventario en RegistroSubastas

+!refrescar_inventario_gui
    <- for (maquinaria_monitoreada(Ns)) {
           !refrescar_maquinaria_gui(Ns);
       };
       for (material_monitoreado(Ns)) {
           !refrescar_material_gui(Ns);
       }.

+!refrescar_maquinaria_gui(Ns): Ns::tipo(Tipo) & Ns::status(Est) & Ns::disponibles(D)& Ns::num_maquinas(Tot) & Ns::km_recorridos(Km) & Ns::km_mantenimiento(Max)
    <- subasta::actualizarMaquinariaGui(Ns, Tipo, Est, D, Tot, Km, Max).
+!refrescar_maquinaria_gui(_) : true <- true.

+!refrescar_material_gui(Ns): Ns::tipo(Tipo) & Ns::cantidad(Cant) & Ns::peligroso(Pel)
    <- subasta::actualizarMaterialGui(Ns, Tipo, Cant, Pel).
+!refrescar_material_gui(_) : true <- true.

+Ns::status(_)        : maquinaria_monitoreada(Ns) <- !refrescar_maquinaria_gui(Ns).
+Ns::disponibles(_)   : maquinaria_monitoreada(Ns) <- !refrescar_maquinaria_gui(Ns).
+Ns::km_recorridos(_) : maquinaria_monitoreada(Ns) <- !refrescar_maquinaria_gui(Ns).
+Ns::cantidad(C) : material_monitoreado(Ns) <- !refrescar_material_gui(Ns); 
       if (C <= 2) { //Si menos de 2 semillas
           .print("[GestorRecursos] Stock bajo en ", Ns, " (", C, " uds). Reponiendo 10...");
           Ns::reponer(10);
       }.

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
        if (.atom(Detalles) | .string(Detalles)){
            !asignar_recurso(Detalles, 1);       // TODO (Guillermo): reservar/asignar material o semillas disponibles
        };
       .wait(400);
       !finalizar_incidencia(Id, falta_recursos, Solicitante, recursos_asignados).


+!asignar_recurso(Objetivo, Cantidad): joined(w, WId) & .number(Cantidad) & Cantidad > 0 //Asigna recursos si está en workspace, y cantidad es numPos
    <- if (.string(Objetivo)) { ObjStr = Objetivo } else { .term2string(Objetivo, ObjStr) } //Exige nombreArtefacto como string, si llega como átomo, (semilla_maiz)
                                                                                            //El term2string lo convierte a texto 
       lookupArtifact(ObjStr, MatId)[wid(WId)]; //Busca artefacto en w y lo mete en MatId
       consumir(Cantidad)[artifact_id(MatId)]; //Ejecuta consumir de Material.java
       .print("[GestorRecursos] Asignadas ", Cantidad, " uds de ", ObjStr, ".").

-!asignar_recurso(Objetivo, Cantidad)[error_msg(Msg)] //Quitarla cuando de error
    <- .print("[GestorRecursos] No se pudo asignar ", Cantidad, " de ", Objetivo, ": ", Msg).



+!ejecutar_resolucion(Id, mantenimiento, detalles(Objetivo, Motivo), Solicitante)
    <- .print("[GestorRecursos] Ejecutando mantenimiento preventivo (", Id, "): ", "Objetivo ",Objetivo, "Motivo ", Motivo);
       // TODO (Guillermo): invocar hacerMantenimiento en el artefacto de maquinaria
       !reparar_maquinaria_objetivo(Objetivo);
       .wait(400);
       !finalizar_incidencia(Id, mantenimiento, Solicitante, mantenimiento_completado).

+!ejecutar_resolucion(Id, mantenimiento, Detalles, Solicitante)
    <- .print("[GestorRecursos] Ejecutando mantenimiento preventivo (", Id, "): ", Detalles);
       // TODO (Guillermo): invocar hacerMantenimiento en el artefacto de maquinaria
        if (.atom(Detalles) | .string(Detalles)) { //Compruebo si Detalles es un átomo de jason, nombre suelto sin "" ni parám. tractor1 o abonadora1...
                                                   // o si entre comillas "tractor1"
                !reparar_maquinaria_objetivo(Detalles);
        };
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
